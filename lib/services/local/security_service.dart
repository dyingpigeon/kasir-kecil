// lib/services/security_service.dart

import 'package:flutter/material.dart';
import 'package:kasir_kecil/database/database_helper.dart';

class SecurityService {
  final _dbHelper = DatabaseHelperNew.instance;

  /// Ambil pengaturan keamanan dari DB
  Future<SecuritySettings> loadSettings() async {
    try {
      final isEnabled = await _dbHelper.security.getAppLockEnabled();
      final timeout = await _dbHelper.security.getAppLockTimeout();

      print('DEBUG loadSettings: enabled=$isEnabled, timeout=$timeout');

      return SecuritySettings(
        appLockEnabled: isEnabled,
        timeoutMinutes: timeout,
      );
    } catch (e) {
      debugPrint("Gagal meload security settings: $e");
      return SecuritySettings(appLockEnabled: false, timeoutMinutes: 5);
    }
  }

  /// Catat log keamanan
  Future<void> log(String eventType, String method) async {
    try {
      debugPrint("Mencatat Log: $eventType | $method");
      await _dbHelper.security.saveLog(eventType, method: method);
    } catch (e) {
      debugPrint("Gagal mencatat log keamanan: $e");
    }
  }
}

class SecuritySettings {
  final bool appLockEnabled;
  final int timeoutMinutes;

  const SecuritySettings({
    required this.appLockEnabled,
    required this.timeoutMinutes,
  });
}
