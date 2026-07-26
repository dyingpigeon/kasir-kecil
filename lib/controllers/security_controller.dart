// lib/controllers/security_controller.dart

import 'package:flutter/material.dart';
import 'package:kasir_kecil/database/database_helper.dart';

class SecurityController extends ChangeNotifier {
  final _dbHelper = DatabaseHelperNew.instance;

  // ==========================================
  // STATE
  // ==========================================
  bool _isLoading = true;
  bool _appLockEnabled = false;
  int _selectedTimeout = 5;
  List<Map<String, dynamic>> _logs = [];

  // ==========================================
  // GETTERS
  // ==========================================
  bool get isLoading => _isLoading;
  bool get appLockEnabled => _appLockEnabled;
  int get selectedTimeout => _selectedTimeout;
  List<Map<String, dynamic>> get logs => List.unmodifiable(_logs);

  // ==========================================
  // LOAD DATA
  // ==========================================
  Future<void> loadData() async {
    _isLoading = true;
    notifyListeners();

    try {
      _appLockEnabled = await _dbHelper.security.getAppLockEnabled();
      _selectedTimeout = await _dbHelper.security.getAppLockTimeout();
      _logs = await _dbHelper.security.getRecentLogs();
    } catch (e) {
      debugPrint("Error loading security data: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ==========================================
  // ACTIONS
  // ==========================================
  Future<void> toggleAppLock(bool enabled) async {
    _appLockEnabled = enabled;
    notifyListeners();

    await _dbHelper.security.setAppLockEnabled(enabled);
    await _dbHelper.security.saveLog(
      enabled ? 'app_locked' : 'app_unlocked',
      method: 'manual',
    );
  }

  Future<void> updateTimeout(int minutes) async {
    _selectedTimeout = minutes;
    notifyListeners();

    await _dbHelper.security.setAppLockTimeout(minutes);
  }
}
