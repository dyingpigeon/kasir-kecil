import 'dart:async';
import 'package:flutter/material.dart';
import 'package:kasir_kecil/services/local/security_service.dart';
import 'package:kasir_kecil/services/local/pin_service.dart';
import 'package:kasir_kecil/utils/auth_helper.dart';

class AppLockWrapper extends StatefulWidget {
  final Widget child;

  const AppLockWrapper({super.key, required this.child});

  @override
  State<AppLockWrapper> createState() => _AppLockWrapperState();
}

class _AppLockWrapperState extends State<AppLockWrapper>
    with WidgetsBindingObserver {
  final SecurityService _securityService = SecurityService();
  final PinService _pinService = PinService();

  Timer? _idleTimer;
  int _idleMinutes = 5;
  bool _isAppLockActiveInSettings = false;
  bool _isLocked = false;
  bool _isProcessingAuth = false;
  bool _wasSentToBackground = false;
  bool _hasBiometrics = false;

  String _enteredPin = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadSecuritySettings();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _idleTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadSecuritySettings() async {
    // Beri waktu Secure Storage selesai migration
    await Future.delayed(const Duration(milliseconds: 500));

    final settings = await _securityService.loadSettings();
    final hasBio = await AuthHelper.canCheckBiometrics();
    if (!mounted) return;

    setState(() {
      _isAppLockActiveInSettings = settings.appLockEnabled;
      _idleMinutes = settings.timeoutMinutes;
      _isLocked = settings.appLockEnabled;
      _hasBiometrics = hasBio;
    });

    if (_isAppLockActiveInSettings) {
      _lockApp(triggerEvent: 'app_locked');
    }
  }

  void _startTimer() {
    _idleTimer?.cancel();
    if (!_isAppLockActiveInSettings || _idleMinutes == 0) return;
    if (_isLocked || _isProcessingAuth) return;

    _idleTimer = Timer(Duration(minutes: _idleMinutes), () {
      _lockApp(triggerEvent: 'timeout_locked');
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      if (!_isProcessingAuth) {
        _wasSentToBackground = true;
        _idleTimer?.cancel();
      }
    }
    if (state == AppLifecycleState.resumed) {
      print(
        'DEBUG: App Resumed, _wasSentToBackground=$_wasSentToBackground, _isAppLockActiveInSettings=$_isAppLockActiveInSettings',
      );
      if (_wasSentToBackground) {
        _wasSentToBackground = false;
        _reloadAndLock();
      }
    }
  }

  Future<void> _reloadAndLock() async {
    final settings = await _securityService.loadSettings();
    final hasBio = await AuthHelper.canCheckBiometrics();
    print('DEBUG _reloadAndLock: enabled=${settings.appLockEnabled}');
    if (!mounted) return;

    setState(() {
      _isAppLockActiveInSettings = settings.appLockEnabled;
      _idleMinutes = settings.timeoutMinutes;
      _hasBiometrics = hasBio;
    });

    if (_isAppLockActiveInSettings) {
      _lockApp(triggerEvent: 'app_locked');
    } else {
      _startTimer();
    }
  }

  Future<void> _lockApp({String? triggerEvent}) async {
    print('DEBUG: _lockApp called, trigger=$triggerEvent');
    if (_isProcessingAuth) return;

    if (triggerEvent != null) {
      await _securityService.log(triggerEvent, 'system_auto');
    }

    setState(() {
      _isLocked = true;
      _isProcessingAuth = true;
      _enteredPin = '';
    });
    _idleTimer?.cancel();

    // Cek PIN Mandiri sebelum coba biometrik
    final hasCustomPin = await _pinService.hasPin();
    print('DEBUG: hasCustomPin=$hasCustomPin');

    // Coba autentikasi biometrik
    final authResult = await AuthHelper.authenticateWithResult(
      reason: 'Aplikasi terkunci. Silakan verifikasi.',
    );
    print('DEBUG: authResult=$authResult');

    if (authResult == AuthResult.success) {
      await _securityService.log('unlock_success', 'local_auth');
      _bukaKunci();
      return;
    }

    if (authResult == AuthResult.noBiometrics) {
      // HP tidak punya biometrik → andalkan PIN Mandiri
      if (!hasCustomPin) {
        // Tidak ada keamanan apapun → bypass
        print('DEBUG: Tidak ada biometrik dan PIN → bypass');
        _bukaKunci();
        return;
      }
      // Ada PIN Mandiri → tampilkan Numpad
      print('DEBUG: Tampilkan Numpad (no biometrics)');
      if (mounted) setState(() => _isProcessingAuth = false);
      return;
    }

    // AuthResult.failed → user tekan back / gagal biometrik
    // Jangan bypass! Tampilkan Numpad jika ada PIN, atau tetap terkunci
    print('DEBUG: Biometrik gagal/dibatalkan');
    if (mounted) setState(() => _isProcessingAuth = false);
    // _isLocked tetap true → UI akan tampilkan numpad atau layar terkunci
  }

  void _bukaKunci() {
    if (mounted) {
      setState(() {
        _isLocked = false;
        _isProcessingAuth = false;
      });
      _startTimer();
    }
  }

  void _onNumPress(String num) {
    if (_enteredPin.length < 6) {
      setState(() => _enteredPin += num);
      if (_enteredPin.length == 6) {
        _verifikasiPin();
      }
    }
  }

  void _onDelete() {
    if (_enteredPin.isNotEmpty) {
      setState(
        () => _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1),
      );
    }
  }

  Future<void> _verifikasiPin() async {
    final isValid = await _pinService.verifyPin(_enteredPin);
    if (isValid) {
      await _securityService.log('unlock_success', 'custom_pin');
      _bukaKunci();
    } else {
      await _securityService.log('unlock_failed', 'custom_pin');
      setState(() => _enteredPin = '');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('PIN Salah!'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLocked) {
      return Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _startTimer(),
        onPointerMove: (_) => _startTimer(),
        child: widget.child,
      );
    }

    if (_isProcessingAuth) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // Layar PIN / terkunci
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock, size: 60, color: Colors.teal),
            const SizedBox(height: 16),
            const Text(
              'Masukkan PIN Aplikasi',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 32),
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
                    color: index < _enteredPin.length
                        ? Colors.teal
                        : Colors.grey.shade300,
                  ),
                );
              }),
            ),
            const SizedBox(height: 48),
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
                      onPressed: _onDelete,
                      icon: const Icon(Icons.backspace, size: 30),
                    );
                  }
                  final number = index == 10 ? '0' : '${index + 1}';
                  return InkWell(
                    onTap: () => _onNumPress(number),
                    borderRadius: BorderRadius.circular(50),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.grey.shade100,
                      ),
                      child: Text(
                        number,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            // Tombol sidik jari (hanya muncul jika HP punya biometrik)
            if (_hasBiometrics)
              TextButton.icon(
                onPressed: () {
                  setState(() => _isProcessingAuth = true);
                  _lockApp();
                },
                icon: const Icon(Icons.fingerprint, size: 28),
                label: const Text('Gunakan Sidik Jari'),
              ),
          ],
        ),
      ),
    );
  }
}
