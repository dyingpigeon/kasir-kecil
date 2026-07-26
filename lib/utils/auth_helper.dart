// lib/utils/auth_helper.dart

import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';

enum AuthResult {
  success, // Biometrik berhasil
  noBiometrics, // HP tidak punya biometrik aktif → fallback PIN Mandiri
  failed, // User batal / gagal verifikasi
}

class AuthHelper {
  static final LocalAuthentication _auth = LocalAuthentication();

  static Future<bool> canCheckBiometrics() async {
    try {
      final isSupported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      final availableBiometrics = await _auth.getAvailableBiometrics();
      return isSupported && canCheck && availableBiometrics.isNotEmpty;
    } on PlatformException catch (_) {
      return false;
    }
  }

  /// Versi baru: kembalikan AuthResult bukan bool
  static Future<AuthResult> authenticateWithResult({
    String reason = 'Aplikasi terkunci otomatis.',
  }) async {
    try {
      final hasBiometrics = await canCheckBiometrics();
      if (!hasBiometrics) {
        return AuthResult.noBiometrics; // ← HP memang tidak punya biometrik
      }

      final success = await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
        sensitiveTransaction: true,
        authMessages: const [
          AndroidAuthMessages(
            signInHint: 'Verifikasi sidik jari/wajah Anda',
            cancelButton: 'Gunakan PIN Aplikasi',
          ),
        ],
      );

      return success ? AuthResult.success : AuthResult.failed;
    } on PlatformException catch (e) {
      print("❌ PlatformException: code=${e.code} | message=${e.message}");
      return AuthResult.failed;
    } catch (e) {
      print("❌ General Error: $e");
      return AuthResult.failed;
    }
  }

  /// Versi lama tetap ada agar AppLockWrapper tidak perlu diubah
  static Future<bool> authenticateUser({
    String reason = 'Aplikasi terkunci otomatis.',
  }) async {
    final result = await authenticateWithResult(reason: reason);
    return result == AuthResult.success;
  }
}
