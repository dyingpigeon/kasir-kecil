// lib/services/local/security_service.dart

import 'package:flutter/material.dart';
import 'package:kasir_kecil/database/database_helper.dart';

class SecurityService {
  final _dbHelper = DatabaseHelperNew.instance;

  Future<SecuritySettings> loadSettings() async {
    try {
      final isEnabled = await _dbHelper.security.getAppLockEnabled();
      final timeout = await _dbHelper.security.getAppLockTimeout();
      final biometricEnabled = await _dbHelper.security.getBiometricEnabled();

      return SecuritySettings(
        appLockEnabled: isEnabled,
        timeoutMinutes: timeout,
        biometricEnabled: biometricEnabled,
      );
    } catch (e) {
      debugPrint("Gagal meload security settings: $e");
      return const SecuritySettings(
        appLockEnabled: false,
        timeoutMinutes: 5,
        biometricEnabled: false,
      );
    }
  }

  Future<void> log(String eventType, String method) async {
    try {
      await _dbHelper.security.saveLog(eventType, method: method);
    } catch (e) {
      debugPrint("Gagal mencatat log keamanan: $e");
    }
  }
}

class SecuritySettings {
  final bool appLockEnabled;
  final int timeoutMinutes;
  final bool biometricEnabled;

  const SecuritySettings({
    required this.appLockEnabled,
    required this.timeoutMinutes,
    required this.biometricEnabled,
  });
}
