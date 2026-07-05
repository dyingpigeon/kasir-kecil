import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

class AuthHelper {
  static final LocalAuthentication _auth = LocalAuthentication();

  /// 1. Cek apakah perangkat mendukung autentikasi biometrik/PIN
  static Future<bool> isDeviceSupported() async {
    return await _auth.isDeviceSupported();
  }

  /// 2. Cek apakah user sudah mengaktifkan biometrik/PIN di pengaturan HP mereka
  static Future<bool> canCheckBiometrics() async {
    try {
      return await _auth.canCheckBiometrics;
    } on PlatformException catch (_) {
      return false;
    }
  }

  /// 3. Fungsi utama untuk memunculkan permintaan kunci layar (PIN / Biometrik)
  static Future<bool> authenticateUser({
    String reason = 'Aplikasi terkunci otomatis.',
  }) async {
    try {
      final isSupported = await isDeviceSupported();

      // 1. Jika HP-nya memang tipe lama yang tidak mendukung sistem kunci layar sama sekali
      if (!isSupported) {
        return true; // Otomatis lolos (bypass)
      }

      // 2. Coba panggil dialog autentikasi Android
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
    } on PlatformException catch (e) {
      // 3. Tangkap error jika HP mendukung, TAPI user tidak mengaktifkan PIN/Kunci Layar
      if (e.code == 'NotEnrolled' ||
          e.code == 'PasscodeNotSet' ||
          e.code == 'NotAvailable') {
        print("Bypass Kunci: HP tidak dipasangi PIN/Kunci Layar.");
        return true; // Otomatis lolos (bypass) agar tidak nyangkut
      }

      print("Error autentikasi: ${e.message}");
      return false; // Error lain (misal batal/sensor kotor) tetap dianggap gagal
    } catch (e) {
      return false;
    }
  }
}
