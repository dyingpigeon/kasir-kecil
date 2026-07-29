// lib/controllers/security_controller.dart

import 'package:flutter/material.dart';
import 'package:kasir_kecil/database/database_helper.dart';

class SecurityController extends ChangeNotifier {
  final _dbHelper = DatabaseHelperNew.instance;

  bool _isLoading = true;
  bool _appLockEnabled = false;
  bool _biometricEnabled = false;
  int _selectedTimeout = 5;
  List<Map<String, dynamic>> _logs = [];

  bool get isLoading => _isLoading;
  bool get appLockEnabled => _appLockEnabled;
  bool get biometricEnabled => _biometricEnabled;
  int get selectedTimeout => _selectedTimeout;
  List<Map<String, dynamic>> get logs => List.unmodifiable(_logs);

  Future<void> loadData() async {
    _isLoading = true;
    notifyListeners();

    try {
      _appLockEnabled = await _dbHelper.security.getAppLockEnabled();
      _selectedTimeout = await _dbHelper.security.getAppLockTimeout();
      _biometricEnabled = await _dbHelper.security.getBiometricEnabled();
      _logs = await _dbHelper.security.getRecentLogs();
    } catch (e) {
      debugPrint("Error loading security data: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> toggleAppLock(bool enabled) async {
    _appLockEnabled = enabled;
    if (!enabled) _biometricEnabled = false; // matikan biometrik juga
    notifyListeners();

    await _dbHelper.security.setAppLockEnabled(enabled);
    if (!enabled) await _dbHelper.security.setBiometricEnabled(false);
    await _dbHelper.security.saveLog(
      enabled ? 'app_locked' : 'app_unlocked',
      method: 'manual',
    );
  }

  Future<void> toggleBiometric(bool enabled) async {
    _biometricEnabled = enabled;
    notifyListeners();
    await _dbHelper.security.setBiometricEnabled(enabled);
  }

  Future<void> updateTimeout(int minutes) async {
    _selectedTimeout = minutes;
    notifyListeners();
    await _dbHelper.security.setAppLockTimeout(minutes);
  }
}
