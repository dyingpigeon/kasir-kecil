// lib/services/local/pin_service.dart
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PinService {
  static const String _pinKey = 'app_custom_pin_hybrid';
  static const String _storageTypeKey =
      'app_pin_storage_type'; // 'secure' atau 'prefs'

  final _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  /// Test apakah Secure Storage benar-benar bisa dipakai di HP ini
  Future<bool> _isSecureStorageWorking() async {
    const testKey = 'pin_service_health_check';
    const testValue = 'ok';
    try {
      await _secureStorage
          .write(key: testKey, value: testValue)
          .timeout(const Duration(seconds: 2));
      final result = await _secureStorage
          .read(key: testKey)
          .timeout(const Duration(seconds: 2));
      await _secureStorage.delete(key: testKey);
      return result == testValue;
    } catch (e) {
      print("⚠️ Secure Storage tidak berfungsi di HP ini: $e");
      return false;
    }
  }

  Future<bool> hasPin() async {
    // Cek di SharedPreferences dulu (lebih cepat & reliable)
    try {
      final prefs = await SharedPreferences.getInstance();
      final prefsPin = prefs.getString(_pinKey);
      if (prefsPin != null && prefsPin.isNotEmpty) return true;
    } catch (_) {}

    // Cek di Secure Storage dengan timeout ketat
    try {
      final securePin = await _secureStorage
          .read(key: _pinKey)
          .timeout(const Duration(seconds: 2));
      if (securePin != null && securePin.isNotEmpty) return true;
    } catch (_) {}

    return false;
  }

  Future<bool> setPin(String pin) async {
    if (pin.length != 6) return false;

    // Test dulu apakah Secure Storage bisa dipakai
    final secureWorks = await _isSecureStorageWorking();

    if (secureWorks) {
      try {
        await _secureStorage.write(key: _pinKey, value: pin);
        // Tandai bahwa PIN disimpan di secure storage
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_storageTypeKey, 'secure');
        print("✅ PIN disimpan di Secure Storage");
        return true;
      } catch (e) {
        print("⚠️ Secure Storage write gagal: $e");
      }
    }

    // Fallback: SharedPreferences
    try {
      final prefs = await SharedPreferences.getInstance();
      final encodedPin = base64Encode(utf8.encode(pin));
      await prefs.setString(_pinKey, encodedPin);
      await prefs.setString(_storageTypeKey, 'prefs');
      print("✅ PIN disimpan di SharedPreferences (fallback)");
      return true;
    } catch (e) {
      print("❌ Gagal menyimpan PIN: $e");
      return false;
    }
  }

  Future<bool> verifyPin(String inputPin) async {
    final prefs = await SharedPreferences.getInstance();
    final storageType = prefs.getString(_storageTypeKey);

    // Cek SharedPreferences dulu (lebih cepat)
    final prefsPin = prefs.getString(_pinKey);
    if (prefsPin != null && prefsPin.isNotEmpty) {
      try {
        final decoded = utf8.decode(base64Decode(prefsPin));
        if (decoded == inputPin) return true;
      } catch (_) {
        // Mungkin disimpan tanpa encoding (dari versi lama)
        if (prefsPin == inputPin) return true;
      }
    }

    // Coba Secure Storage
    try {
      final securePin = await _secureStorage
          .read(key: _pinKey)
          .timeout(const Duration(seconds: 2));
      if (securePin != null) return securePin == inputPin;
    } catch (_) {}

    return false;
  }

  Future<void> deletePin() async {
    try {
      await _secureStorage
          .delete(key: _pinKey)
          .timeout(const Duration(seconds: 2));
    } catch (_) {}

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_pinKey);
      await prefs.remove(_storageTypeKey);
    } catch (_) {}
  }
}
