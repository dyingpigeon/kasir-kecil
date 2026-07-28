// lib/widgets/app_lock_wrapper.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:kasir_kecil/services/local/security_service.dart';
import 'package:kasir_kecil/services/local/pin_service.dart';
import 'package:kasir_kecil/utils/auth_helper.dart';

/// Observer yang diberikan ke MaterialApp.navigatorObservers
/// agar AppLockManager bisa tahu kapan app resume dari background
class AppLockNavigatorObserver extends NavigatorObserver {
  static final AppLockNavigatorObserver instance = AppLockNavigatorObserver._();
  AppLockNavigatorObserver._();

  _AppLockManagerState? _managerState;

  void _attach(_AppLockManagerState state) => _managerState = state;
  void _detach(_AppLockManagerState state) {
    if (_managerState == state) _managerState = null;
  }
}

/// Taruh ini setinggi mungkin di widget tree (langsung di bawah MaterialApp)
/// dan daftarkan AppLockNavigatorObserver ke MaterialApp.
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

  Timer? _idleTimer;
  int _idleMinutes = 5;
  bool _isAppLockActiveInSettings = false;
  bool _isLocked = false;
  bool _isInitializing = false;
  bool _wasSentToBackground = false;
  bool _hasBiometrics = false;
  bool _hasCustomPin = false;

  String _lockMode = 'biometric'; // 'biometric' | 'pin'
  String _enteredPin = '';

  OverlayEntry? _overlayEntry;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppLockNavigatorObserver.instance._attach(this);
    _loadSecuritySettings();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AppLockNavigatorObserver.instance._detach(this);
    _idleTimer?.cancel();
    _removeOverlay();
    super.dispose();
  }

  // ── Settings ─────────────────────────────────────────────────

  Future<void> _loadSecuritySettings() async {
    setState(() => _isInitializing = true);
    await Future.delayed(const Duration(milliseconds: 500));

    final settings = await _securityService.loadSettings();
    final hasBio = await AuthHelper.canCheckBiometrics();
    final hasPin = await _pinService.hasPin();
    if (!mounted) return;

    _isAppLockActiveInSettings = settings.appLockEnabled;
    _idleMinutes = settings.timeoutMinutes;
    _hasBiometrics = hasBio;
    _hasCustomPin = hasPin;
    _isInitializing = false;

    if (_isAppLockActiveInSettings) {
      _lockApp(triggerEvent: 'app_locked');
    }
  }

  Future<void> _reloadSettings() async {
    final settings = await _securityService.loadSettings();
    final hasBio = await AuthHelper.canCheckBiometrics();
    final hasPin = await _pinService.hasPin();
    if (!mounted) return;

    _isAppLockActiveInSettings = settings.appLockEnabled;
    _idleMinutes = settings.timeoutMinutes;
    _hasBiometrics = hasBio;
    _hasCustomPin = hasPin;
  }

  // ── Lifecycle ─────────────────────────────────────────────────

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      if (!_isInitializing) {
        _wasSentToBackground = true;
        _idleTimer?.cancel();
      }
    }
    if (state == AppLifecycleState.resumed && _wasSentToBackground) {
      _wasSentToBackground = false;
      _onResumeFromBackground();
    }
  }

  Future<void> _onResumeFromBackground() async {
    await _reloadSettings();
    if (_isAppLockActiveInSettings) {
      _lockApp(triggerEvent: 'app_locked');
    } else {
      _startTimer();
    }
  }

  // ── Timer ─────────────────────────────────────────────────────

  void _startTimer() {
    _idleTimer?.cancel();
    if (!_isAppLockActiveInSettings || _idleMinutes == 0) return;
    if (_isLocked || _isInitializing) return;

    _idleTimer = Timer(Duration(minutes: _idleMinutes), () {
      _lockApp(triggerEvent: 'timeout_locked');
    });
  }

  void _resetTimer() {
    if (!_isLocked) _startTimer();
  }

  // ── Lock / Unlock ─────────────────────────────────────────────

  Future<void> _lockApp({String? triggerEvent}) async {
    if (_isInitializing || _isLocked) return;

    if (triggerEvent != null) {
      await _securityService.log(triggerEvent, 'system_auto');
    }

    _idleTimer?.cancel();
    _hasCustomPin = await _pinService.hasPin();

    if (!mounted) return;

    _isLocked = true;
    _enteredPin = '';
    _lockMode = _hasBiometrics ? 'biometric' : 'pin';

    _showOverlay();

    if (_hasBiometrics) {
      _triggerBiometric();
    }
  }

  void _bukaKunci() {
    if (!mounted) return;
    _isLocked = false;
    _isInitializing = false;
    _enteredPin = '';
    _removeOverlay();
    _startTimer();
  }

  // ── Overlay ───────────────────────────────────────────────────

  void _showOverlay() {
    _removeOverlay(); // pastikan tidak double
    final overlayState = Overlay.maybeOf(context);
    if (overlayState == null) return;

    _overlayEntry = OverlayEntry(builder: (_) => _LockOverlay(state: this));
    overlayState.insert(_overlayEntry!);
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _refreshOverlay() {
    _overlayEntry?.markNeedsBuild();
  }

  // ── Biometrik ─────────────────────────────────────────────────

  Future<void> _triggerBiometric() async {
    _isInitializing = true;
    _refreshOverlay();

    final authResult = await AuthHelper.authenticateWithResult(
      reason: 'Aplikasi terkunci. Silakan verifikasi.',
    );

    if (!mounted) return;

    if (authResult == AuthResult.success) {
      await _securityService.log('unlock_success', 'local_auth');
      _bukaKunci();
    } else if (authResult == AuthResult.noBiometrics) {
      _isInitializing = false;
      _lockMode = _hasCustomPin ? 'pin' : 'biometric';
      if (!_hasCustomPin) {
        _bukaKunci();
      } else {
        _refreshOverlay();
      }
    } else {
      // user tekan back / gagal → tetap di layar biometrik
      _isInitializing = false;
      _lockMode = 'biometric';
      _refreshOverlay();
    }
  }

  // ── PIN ───────────────────────────────────────────────────────

  void _onNumPress(String num) {
    if (_enteredPin.length < 6) {
      _enteredPin += num;
      _refreshOverlay();
      if (_enteredPin.length == 6) _verifikasiPin();
    }
  }

  void _onDelete() {
    if (_enteredPin.isNotEmpty) {
      _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
      _refreshOverlay();
    }
  }

  Future<void> _verifikasiPin() async {
    final isValid = await _pinService.verifyPin(_enteredPin);
    if (!mounted) return;

    if (isValid) {
      await _securityService.log('unlock_success', 'custom_pin');
      _bukaKunci();
    } else {
      await _securityService.log('unlock_failed', 'custom_pin');
      _enteredPin = '';
      _refreshOverlay();

      final ctx = context;
      if (mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          const SnackBar(
            content: Text('PIN Salah!'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // ── Build ─────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _resetTimer(),
      onPointerMove: (_) => _resetTimer(),
      child: widget.child,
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

    if (state._isInitializing) {
      return Material(
        color: theme.colorScheme.surface,
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    if (state._lockMode == 'biometric') {
      return _buildBiometricScreen(context, theme);
    }

    return _buildPinScreen(context, theme);
  }

  Widget _buildBiometricScreen(BuildContext context, ThemeData theme) {
    return Material(
      color: theme.colorScheme.surface,
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock, size: 60, color: Colors.teal),
              const SizedBox(height: 16),
              const Text(
                'Aplikasi Terkunci',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Gunakan sidik jari atau wajah untuk membuka',
                style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),
              ElevatedButton.icon(
                onPressed: state._triggerBiometric,
                icon: const Icon(Icons.fingerprint, size: 28),
                label: const Text('Gunakan Sidik Jari / Wajah'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                ),
              ),
              if (state._hasCustomPin) ...[
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () {
                    state._lockMode = 'pin';
                    state._enteredPin = '';
                    state._refreshOverlay();
                  },
                  child: const Text('Gunakan PIN Aplikasi'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPinScreen(BuildContext context, ThemeData theme) {
    return Material(
      color: theme.colorScheme.surface,
      child: SafeArea(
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
                        ? Colors.teal
                        : Colors.grey.shade300,
                  ),
                );
              }),
            ),
            const SizedBox(height: 48),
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
                      onPressed: state._onDelete,
                      icon: const Icon(Icons.backspace, size: 30),
                    );
                  }
                  final number = index == 10 ? '0' : '${index + 1}';
                  return InkWell(
                    onTap: () => state._onNumPress(number),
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
            if (state._hasBiometrics) ...[
              const SizedBox(height: 16),
              TextButton.icon(
                onPressed: () {
                  state._lockMode = 'biometric';
                  state._enteredPin = '';
                  state._refreshOverlay();
                },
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
