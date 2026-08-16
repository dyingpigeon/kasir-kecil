// lib/widgets/app_lock_wrapper.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:kasir_kecil/controllers/cloud_sync_controller.dart';
import 'package:kasir_kecil/controllers/security_controller.dart';
import 'package:kasir_kecil/services/local/security_service.dart';
import 'package:kasir_kecil/services/local/pin_service.dart';
import 'package:kasir_kecil/services/auto_backup_service.dart';
import 'package:kasir_kecil/utils/auth_helper.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// import 'package:kasir_kecil/controllers/security_controller.dart';

// ── State enum ────────────────────────────────────────────────────────────────

enum _LockState {
  unlocked,
  initializing, // loading settings / proses di background
  biometricPending, // dialog biometrik sedang aktif
  pinRequired, // numpad PIN tampil, siap input
}

// ── Navigator Observer ────────────────────────────────────────────────────────

class AppLockNavigatorObserver extends NavigatorObserver {
  static final AppLockNavigatorObserver instance = AppLockNavigatorObserver._();
  AppLockNavigatorObserver._();

  _AppLockManagerState? _managerState;
  void _attach(_AppLockManagerState s) => _managerState = s;
  void _detach(_AppLockManagerState s) {
    if (_managerState == s) _managerState = null;
  }
}

// ── AppLockManager ────────────────────────────────────────────────────────────

class AppLockManager extends StatefulWidget {
  final Widget child;
  const AppLockManager({super.key, required this.child});

  @override
  State<AppLockManager> createState() => _AppLockManagerState();
}

class _AppLockManagerState extends State<AppLockManager>
    with WidgetsBindingObserver {
  final SecurityService _securityService = SecurityService();
  final PinService _pinService = PinService();

  int _failedPinAttempts = 0; // Menghitung jumlah salah input PIN
  bool _isPinLocked = false;

  Timer? _idleTimer;
  int _idleMinutes = 5;
  bool _isAppLockActiveInSettings = false;
  bool _wasSentToBackground = false;
  bool _hasBiometrics = false;
  bool _hasCustomPin = false;
  bool _biometricEnabledByUser = false;

  _LockState _lockState = _LockState.unlocked;
  String _enteredPin = '';

  OverlayEntry? _overlayEntry;

  // ── Lifecycle ───────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppLockNavigatorObserver.instance._attach(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSecuritySettings();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AppLockNavigatorObserver.instance._detach(this);
    _idleTimer?.cancel();
    // _removeOverlay();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      // Jangan set flag kalau sedang proses biometrik
      if (_lockState != _LockState.initializing &&
          _lockState != _LockState.biometricPending) {
        _wasSentToBackground = true;
        _idleTimer?.cancel();
      }
    }
    if (state == AppLifecycleState.resumed && _wasSentToBackground) {
      _wasSentToBackground = false;
      _onResumeFromBackground();
    }
  }

  // ── Settings ────────────────────────────────────────────────────

  Future<void> _loadSecuritySettings() async {
    print("DEBUG: _loadSecuritySettings START");
    _lockState = _LockState.initializing;
    // _showOverlay();

    await Future.delayed(const Duration(milliseconds: 200));

    final results = await Future.wait([
      _securityService.loadSettings(),
      AuthHelper.canCheckBiometrics(),
      _pinService.hasPin(),
    ]);

    if (!mounted) return;

    final settings = results[0] as SecuritySettings;
    print(
      "DEBUG: appLockEnabled=${settings.appLockEnabled}, biometric=${settings.biometricEnabled}",
    );
    print("DEBUG: hasBiometrics=${results[1]}, hasPin=${results[2]}");

    _isAppLockActiveInSettings = settings.appLockEnabled;
    _idleMinutes = settings.timeoutMinutes;
    _biometricEnabledByUser = settings.biometricEnabled;
    _hasBiometrics = results[1] as bool;
    _hasCustomPin = results[2] as bool;

    if (_isAppLockActiveInSettings) {
      _lockState = _LockState.unlocked;
      print("DEBUG: masuk _transisiKeLock");
      _transisiKeLock(triggerEvent: 'app_locked');
    } else {
      print("DEBUG: app lock tidak aktif, unlock");
      _lockState = _LockState.unlocked;
      // _removeOverlay();
      _startTimer();
    }
  }

  Future<void> _reloadSettings() async {
    final results = await Future.wait([
      _securityService.loadSettings(),
      AuthHelper.canCheckBiometrics(),
      _pinService.hasPin(),
    ]);

    if (!mounted) return;

    final settings = results[0] as SecuritySettings;
    _isAppLockActiveInSettings = settings.appLockEnabled;
    _idleMinutes = settings.timeoutMinutes;
    _biometricEnabledByUser = settings.biometricEnabled;
    _hasBiometrics = results[1] as bool;
    _hasCustomPin = results[2] as bool;
  }

  Future<void> _onResumeFromBackground() async {
    await _reloadSettings();
    if (!mounted) return;

    if (_isAppLockActiveInSettings) {
      _transisiKeLock(triggerEvent: 'app_locked');
    } else {
      _startTimer();
    }

    // Delay backup agar DB tidak bentrok dengan load data awal
    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      try {
        final cloud = context.read<CloudSyncController>();
        final prefs = SharedPreferences.getInstance();
        prefs.then((p) {
          final frequency =
              p.getString('cloud_backup_frequency') ?? '1x sehari';
          AutoBackupService()
              .checkAndRun(
                frequency: frequency,
                autoBackupEnabled: cloud.autoBackupEnabled,
                cloudEnabled: cloud.isLoggedIn,
                cloudController: cloud,
              )
              .catchError((_) {});
        });
      } catch (_) {}
    });
  }
  // ── Timer ───────────────────────────────────────────────────────

  void _startTimer() {
    _idleTimer?.cancel();
    if (!_isAppLockActiveInSettings || _idleMinutes == 0) return;
    if (_lockState != _LockState.unlocked) return;

    _idleTimer = Timer(Duration(minutes: _idleMinutes), () {
      _transisiKeLock(triggerEvent: 'timeout_locked');
    });
  }

  void _resetTimer() {
    if (_lockState == _LockState.unlocked) _startTimer();
  }

  // ── Lock ────────────────────────────────────────────────────────

  // void _transisiKeLock({String? triggerEvent}) {
  //   print("DEBUG: _transisiKeLock dipanggil, lockState=$_lockState");
  //   if (_lockState == _LockState.initializing ||
  //       _lockState == _LockState.biometricPending) {
  //     print("DEBUG: _transisiKeLock di-skip karena state=$_lockState");
  //     return;
  //   }

  //   _idleTimer?.cancel();

  //   // Log fire-and-forget agar tidak block UI
  //   if (triggerEvent != null) {
  //     _securityService.log(triggerEvent, 'system_auto').catchError((_) {});
  //   }

  //   // Refresh hasCustomPin di background
  //   _pinService.hasPin().then((val) {
  //     if (mounted) _hasCustomPin = val;
  //   });

  //   _enteredPin = '';
  //   _lockState = _LockState.pinRequired; // selalu mulai dari PIN
  //   _showOverlay();

  //   // Biometrik popup otomatis di atas numpad, jika user aktifkan
  //   if (_biometricEnabledByUser && _hasBiometrics) {
  //     Future.delayed(const Duration(milliseconds: 1000), _triggerBiometric);
  //   }
  //   print(
  //     "DEBUG: overlay akan ditampilkan, biometricEnabled=$_biometricEnabledByUser, hasBio=$_hasBiometrics",
  //   );
  // }

  // void _bukaKunci() {
  //   if (!mounted) return;
  //   _lockState = _LockState.unlocked;
  //   _enteredPin = '';
  //   _removeOverlay();
  //   _startTimer();
  // }

  // // ── Overlay ─────────────────────────────────────────────────────

  // void _showOverlay() {
  //   if (_overlayEntry != null) {
  //     print("DEBUG: overlay sudah ada, refresh saja");

  //     _refreshOverlay();
  //     return;
  //   }

  //   // Coba langsung dulu
  //   final overlayState = Overlay.maybeOf(context);
  //   if (overlayState != null) {
  //     _overlayEntry = OverlayEntry(builder: (_) => _LockOverlay(state: this));
  //     overlayState.insert(_overlayEntry!);
  //     return;
  //   }

  //   // Fallback: pakai postFrameCallback jika Overlay belum siap
  //   WidgetsBinding.instance.addPostFrameCallback((_) {
  //     if (!mounted || _overlayEntry != null) return;
  //     final overlay = Overlay.maybeOf(context);
  //     if (overlay == null) {
  //       // Coba sekali lagi di frame berikutnya
  //       WidgetsBinding.instance.addPostFrameCallback((_) {
  //         if (!mounted || _overlayEntry != null) return;
  //         final overlay2 = Overlay.maybeOf(context);
  //         if (overlay2 == null) return;
  //         _overlayEntry = OverlayEntry(
  //           builder: (_) => _LockOverlay(state: this),
  //         );
  //         overlay2.insert(_overlayEntry!);
  //       });
  //       return;
  //     }
  //     _overlayEntry = OverlayEntry(builder: (_) => _LockOverlay(state: this));
  //     overlay.insert(_overlayEntry!);
  //   });
  // }

  // void _removeOverlay() {
  //   _overlayEntry?.remove();
  //   _overlayEntry = null;
  // }

  // void _refreshOverlay() {
  //   _overlayEntry?.markNeedsBuild();
  // }

  // // ── Biometrik ───────────────────────────────────────────────────

  // Future<void> _triggerBiometric() async {
  //   if (!mounted) return;
  //   _lockState = _LockState.biometricPending;
  //   _refreshOverlay();

  //   final authResult = await AuthHelper.authenticateWithResult(
  //     reason: 'Aplikasi terkunci. Silakan verifikasi.',
  //   );

  //   if (!mounted) return;

  //   if (authResult == AuthResult.success) {
  //     _securityService.log('unlock_success', 'local_auth').catchError((_) {});
  //     _bukaKunci();
  //   } else {
  //     // Gagal/batal → kembali ke numpad
  //     _lockState = _LockState.pinRequired;
  //     _refreshOverlay();
  //   }
  // }

  // // ── PIN ─────────────────────────────────────────────────────────

  // void _onNumPress(String num) {
  //   if (_lockState != _LockState.pinRequired) return;
  //   if (_enteredPin.length < 6) {
  //     _enteredPin += num;
  //     _refreshOverlay();
  //     if (_enteredPin.length == 6) _verifikasiPin();
  //   }
  // }

  // void _onDelete() {
  //   if (_enteredPin.isNotEmpty) {
  //     _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
  //     _refreshOverlay();
  //   }
  // }

  // Future<void> _verifikasiPin() async {
  //   final isValid = await _pinService.verifyPin(_enteredPin);
  //   if (!mounted) return;

  //   if (isValid) {
  //     _securityService.log('unlock_success', 'custom_pin').catchError((_) {});
  //     _bukaKunci();
  //   } else {
  //     _securityService.log('unlock_failed', 'custom_pin').catchError((_) {});
  //     _enteredPin = '';
  //     _refreshOverlay();
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       const SnackBar(
  //         content: Text('PIN Salah!'),
  //         backgroundColor: Colors.red,
  //       ),
  //     );
  //   }
  // }

  // // ── Build ────────────────────────────────────────────────────────

  // @override
  // // Widget build(BuildContext context) {
  // //   return Listener(
  // //     behavior: HitTestBehavior.translucent,
  // //     onPointerDown: (_) => _resetTimer(),
  // //     onPointerMove: (_) => _resetTimer(),
  // //     child: widget.child,
  // //   );
  // // }
  // // ── Build ────────────────────────────────────────────────────────
  // @override
  // Widget build(BuildContext context) {
  //   // 💡 1. Dengarkan perubahan dari SecurityController secara real-time
  //   final securityCtrl = context.watch<SecurityController>();

  //   // 💡 2. Sinkronisasi memori lokal dengan perubahan baru dari layar Setting
  //   // (Pastikan controller sudah selesai loading data dari DB agar tidak salah timpa)
  //   if (!securityCtrl.isLoading) {
  //     bool isSettingChanged = false;

  //     // Cek apakah ada perubahan durasi
  //     if (_idleMinutes != securityCtrl.selectedTimeout) {
  //       _idleMinutes = securityCtrl.selectedTimeout;
  //       isSettingChanged = true;
  //     }

  //     // Cek apakah fitur lock diaktifkan/dimatikan
  //     if (_isAppLockActiveInSettings != securityCtrl.appLockEnabled) {
  //       _isAppLockActiveInSettings = securityCtrl.appLockEnabled;
  //       isSettingChanged = true;
  //     }

  //     // Cek apakah biometrik diubah
  //     if (_biometricEnabledByUser != securityCtrl.biometricEnabled) {
  //       _biometricEnabledByUser = securityCtrl.biometricEnabled;
  //     }

  //     // 💡 3. Jika ada perubahan dari UI Setting, restart timer SEKARANG JUGA!
  //     if (isSettingChanged) {
  //       // Gunakan microtask agar tidak bentrok dengan proses build UI
  //       Future.microtask(() {
  //         if (mounted) _resetTimer();
  //       });
  //     }
  //   }

  //   return Listener(
  //     behavior: HitTestBehavior.translucent,
  //     onPointerDown: (_) => _resetTimer(),
  //     onPointerMove: (_) => _resetTimer(),
  //     child: widget.child,
  //   );
  // }

  // ── Lock ────────────────────────────────────────────────────────

  void _transisiKeLock({String? triggerEvent}) {
    if (_lockState == _LockState.initializing ||
        _lockState == _LockState.biometricPending) {
      return;
    }

    _idleTimer?.cancel();

    if (triggerEvent != null) {
      _securityService.log(triggerEvent, 'system_auto').catchError((_) {});
    }

    _pinService.hasPin().then((val) {
      if (mounted) _hasCustomPin = val;
    });

    // 💡 GUNAKAN SETSTATE ALIH-ALIH _showOverlay()
    setState(() {
      _enteredPin = '';
      _lockState = _LockState.pinRequired;
    });

    if (_biometricEnabledByUser && _hasBiometrics) {
      Future.delayed(const Duration(milliseconds: 200), _triggerBiometric);
    }
  }

  void _bukaKunci() {
    if (!mounted) return;

    // 💡 GUNAKAN SETSTATE ALIH-ALIH _removeOverlay()
    setState(() {
      _lockState = _LockState.unlocked;
      _enteredPin = '';
    });

    _startTimer();
  }

  // ── Biometrik ───────────────────────────────────────────────────

  Future<void> _triggerBiometric() async {
    if (!mounted) return;

    setState(() {
      _lockState = _LockState.biometricPending;
    });

    final authResult = await AuthHelper.authenticateWithResult(
      reason: 'Aplikasi terkunci. Silakan verifikasi.',
    );

    if (!mounted) return;

    if (authResult == AuthResult.success) {
      _securityService.log('unlock_success', 'local_auth').catchError((_) {});
      _bukaKunci();
    } else {
      setState(() {
        _lockState = _LockState.pinRequired;
      });
    }
  }

  // ── PIN ─────────────────────────────────────────────────────────

  void _onNumPress(String num) {
    if (_lockState != _LockState.pinRequired) return;
    if (_enteredPin.length < 6) {
      setState(() {
        _enteredPin += num;
      });
      if (_enteredPin.length == 6) _verifikasiPin();
    }
  }

  void _onDelete() {
    if (_enteredPin.isNotEmpty) {
      setState(() {
        _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
      });
    }
  }

  // Future<void> _verifikasiPin() async {
  //   final isValid = await _pinService.verifyPin(_enteredPin);
  //   if (!mounted) return;

  //   if (isValid) {
  //     _securityService.log('unlock_success', 'custom_pin').catchError((_) {});
  //     _bukaKunci();
  //   } else {
  //     _securityService.log('unlock_failed', 'custom_pin').catchError((_) {});
  //     setState(() {
  //       _enteredPin = '';
  //     });
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       const SnackBar(
  //         content: Text('PIN Salah!'),
  //         backgroundColor: Colors.red,
  //       ),
  //     );
  //   }
  // }

  Future<void> _verifikasiPin() async {
    // Jika sedang di-block karena 5x salah, tolak verifikasi
    if (_isPinLocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Terlalu banyak percobaan gagal. Silakan tunggu sebentar.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      setState(() => _enteredPin = '');
      return;
    }

    final isValid = await _pinService.verifyPin(_enteredPin);
    if (!mounted) return;

    if (isValid) {
      // 💡 Jika PIN BENAR: Reset hitungan salah ke 0
      _failedPinAttempts = 0;
      _securityService.log('unlock_success', 'custom_pin').catchError((_) {});
      _bukaKunci();
    } else {
      // 💡 Jika PIN SALAH: Tambah hitungan gagal
      _failedPinAttempts++;
      _securityService.log('unlock_failed', 'custom_pin').catchError((_) {});
      setState(() => _enteredPin = '');

      // Cek apakah sudah mencapai limit 5 kali
      if (_failedPinAttempts >= 5) {
        setState(() => _isPinLocked = true);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Salah 5 kali! Aplikasi dikunci selama 30 detik.'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 4),
          ),
        );

        // Timer untuk membuka kembali input PIN setelah 30 detik
        Timer(const Duration(seconds: 30), () {
          if (mounted) {
            setState(() {
              _failedPinAttempts = 0;
              _isPinLocked = false;
            });
          }
        });
      } else {
        // Beri tahu sisa percobaan yang dimiliki
        final sisa = 5 - _failedPinAttempts;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('PIN Salah! Sisa percobaan: $sisa kali.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // ── Build ────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final securityCtrl = context.watch<SecurityController>();

    if (!securityCtrl.isLoading) {
      bool isSettingChanged = false;

      if (_idleMinutes != securityCtrl.selectedTimeout) {
        _idleMinutes = securityCtrl.selectedTimeout;
        isSettingChanged = true;
      }
      if (_isAppLockActiveInSettings != securityCtrl.appLockEnabled) {
        _isAppLockActiveInSettings = securityCtrl.appLockEnabled;
        isSettingChanged = true;
      }
      if (_biometricEnabledByUser != securityCtrl.biometricEnabled) {
        _biometricEnabledByUser = securityCtrl.biometricEnabled;
      }

      if (isSettingChanged) {
        Future.microtask(() {
          if (mounted) _resetTimer();
        });
      }
    }

    // 💡 UBAH BAGIAN RETURN INI MENGGUNAKAN STACK
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _resetTimer(),
      onPointerMove: (_) => _resetTimer(),
      child: Stack(
        textDirection: TextDirection.ltr,
        children: [
          widget.child, // Ini adalah navigator utama (Aplikasi Kasir)
          // Layar PIN akan diletakkan sebagai lapisan di atas aplikasi
          if (_lockState != _LockState.unlocked)
            Positioned.fill(child: _LockOverlay(state: this)),
        ],
      ),
    );
  }
}

// ── Overlay Widget ────────────────────────────────────────────────────────────

class _LockOverlay extends StatelessWidget {
  final _AppLockManagerState state;
  const _LockOverlay({required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Loading atau biometrik sedang berjalan di background
    if (state._lockState == _LockState.initializing ||
        state._lockState == _LockState.biometricPending) {
      return Material(
        color: theme.colorScheme.surface,
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    // Selalu tampilkan numpad PIN
    return _buildPinScreen(context, theme);
  }

  // Widget _buildPinScreen(BuildContext context, ThemeData theme) {
  //   return Material(
  //     color: theme.colorScheme.surface,
  //     child: SafeArea(
  //       child: Column(
  //         mainAxisAlignment: MainAxisAlignment.center,
  //         children: [
  //           const Icon(Icons.lock, size: 60, color: Colors.teal),
  //           const SizedBox(height: 16),
  //           const Text(
  //             'Masukkan PIN Aplikasi',
  //             style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
  //           ),
  //           const SizedBox(height: 32),

  //           // Indikator titik PIN
  //           Row(
  //             mainAxisAlignment: MainAxisAlignment.center,
  //             children: List.generate(6, (index) {
  //               return Container(
  //                 margin: const EdgeInsets.symmetric(horizontal: 8),
  //                 width: 16,
  //                 height: 16,
  //                 decoration: BoxDecoration(
  //                   shape: BoxShape.circle,
  //                   color: index < state._enteredPin.length
  //                       ? Colors.teal
  //                       : Colors.grey.shade300,
  //                 ),
  //               );
  //             }),
  //           ),
  //           const SizedBox(height: 48),

  //           // Numpad
  //           Padding(
  //             padding: const EdgeInsets.symmetric(horizontal: 40),
  //             child: GridView.builder(
  //               shrinkWrap: true,
  //               physics: const NeverScrollableScrollPhysics(),
  //               gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
  //                 crossAxisCount: 3,
  //                 childAspectRatio: 1.2,
  //                 mainAxisSpacing: 16,
  //                 crossAxisSpacing: 16,
  //               ),
  //               itemCount: 12,
  //               itemBuilder: (context, index) {
  //                 if (index == 9) return const SizedBox();
  //                 if (index == 11) {
  //                   return IconButton(
  //                     onPressed: state._onDelete,
  //                     icon: const Icon(Icons.backspace, size: 30),
  //                   );
  //                 }
  //                 final number = index == 10 ? '0' : '${index + 1}';
  //                 return InkWell(
  //                   onTap: () => state._onNumPress(number),
  //                   borderRadius: BorderRadius.circular(50),
  //                   child: Container(
  //                     alignment: Alignment.center,
  //                     decoration: BoxDecoration(
  //                       shape: BoxShape.circle,
  //                       color: Colors.grey.shade100,
  //                     ),
  //                     child: Text(
  //                       number,
  //                       style: const TextStyle(
  //                         fontSize: 28,
  //                         fontWeight: FontWeight.bold,
  //                       ),
  //                     ),
  //                   ),
  //                 );
  //               },
  //             ),
  //           ),

  //           // Tombol sidik jari — hanya jika user mengaktifkannya
  //           if (state._biometricEnabledByUser && state._hasBiometrics) ...[
  //             const SizedBox(height: 16),
  //             TextButton.icon(
  //               onPressed: state._triggerBiometric,
  //               icon: const Icon(Icons.fingerprint, size: 24),
  //               label: const Text('Gunakan Sidik Jari'),
  //             ),
  //           ],
  //         ],
  //       ),
  //     ),
  //   );
  // }

  Widget _buildPinScreen(BuildContext context, ThemeData theme) {
    return Material(
      color: theme.colorScheme.surface,
      child: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              state._isPinLocked ? Icons.lock_clock : Icons.lock,
              size: 60,
              color: state._isPinLocked ? Colors.red : Colors.teal,
            ),
            const SizedBox(height: 16),
            Text(
              state._isPinLocked
                  ? 'Aplikasi Terkunci Sementara'
                  : 'Masukkan PIN Aplikasi',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),

            // 💡 PESAN PERINGATAN SAAT TERKUNCI 5x
            if (state._isPinLocked)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.0),
                child: Text(
                  'Terlalu banyak percobaan gagal.\nSilakan tunggu 30 detik untuk mencoba lagi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.red,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

            const SizedBox(height: 24),

            // Indikator titik PIN
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(6, (index) {
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: index < state._enteredPin.length
                        ? (state._isPinLocked ? Colors.red : Colors.teal)
                        : Colors.grey.shade300,
                  ),
                );
              }),
            ),
            const SizedBox(height: 36),

            // Numpad
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  childAspectRatio: 1.2,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                ),
                itemCount: 12,
                itemBuilder: (context, index) {
                  if (index == 9) return const SizedBox();
                  if (index == 11) {
                    return IconButton(
                      // 💡 Disable hapus jika terkunci
                      onPressed: state._isPinLocked ? null : state._onDelete,
                      icon: Icon(
                        Icons.backspace,
                        size: 30,
                        color: state._isPinLocked
                            ? theme.colorScheme.surface
                            : null,
                      ),
                    );
                  }
                  final number = index == 10 ? '0' : '${index + 1}';
                  return InkWell(
                    // 💡 Disable klik angka jika terkunci
                    onTap: state._isPinLocked
                        ? null
                        : () => state._onNumPress(number),
                    borderRadius: BorderRadius.circular(50),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: state._isPinLocked
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.onSurface,
                      ),
                      child: Text(
                        number,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: state._isPinLocked
                              ? theme.colorScheme.surface
                              : theme.colorScheme.onPrimary,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Tombol sidik jari — tetap aktif atau bisa dicoba kembali
            if (state._biometricEnabledByUser && state._hasBiometrics) ...[
              const SizedBox(height: 16),
              TextButton.icon(
                onPressed: state._triggerBiometric,
                icon: const Icon(Icons.fingerprint, size: 24),
                label: const Text('Gunakan Sidik Jari'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
