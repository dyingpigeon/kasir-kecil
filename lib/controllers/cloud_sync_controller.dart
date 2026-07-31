import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kasir_kecil/database/database_helper.dart';
import 'package:kasir_kecil/services/remote/google_drive_service.dart';

class CloudSyncController extends ChangeNotifier {
  bool isLoggedIn = false;
  bool isLoading = false;
  String userEmail = "Belum terhubung";
  DateTime? lastBackupTime;
  String backupFrequency = '1x sehari';

  bool autoBackupEnabled = true;
  static const _keyAutoBackup = 'auto_backup_enabled';

  static const _keyFrequency = 'cloud_backup_frequency';

  CloudSyncController() {
    _initSilentLogin();
  }

  Future<void> _initSilentLogin() async {
    isLoading = true;
    notifyListeners();

    // Load frekuensi tersimpan
    final prefs = await SharedPreferences.getInstance();
    backupFrequency = prefs.getString(_keyFrequency) ?? '1x sehari';

    final autoBackupVal = prefs.getBool(_keyAutoBackup) ?? true;
    autoBackupEnabled = autoBackupVal;

    final account = await GoogleDriveService.cekLoginSenyap();
    if (account != null) {
      isLoggedIn = true;
      userEmail = account.email;
    } else {
      isLoggedIn = false;
      userEmail = "Belum terhubung";
    }

    isLoading = false;
    notifyListeners();
  }

  Future<void> setAutoBackupEnabled(bool enabled) async {
    autoBackupEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyAutoBackup, enabled);
    // Simpan juga ke DB
    await DatabaseHelperNew.instance.backup.setAutoBackupEnabled(enabled);
    notifyListeners();
  }

  Future<bool> login() async {
    isLoading = true;
    notifyListeners();

    final account = await GoogleDriveService.loginGoogle();
    if (account != null) {
      isLoggedIn = true;
      userEmail = account.email;
      isLoading = false;
      notifyListeners();
      return true;
    } else {
      isLoggedIn = false;
      userEmail = "Belum terhubung";
      isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    isLoading = true;
    notifyListeners();

    await GoogleDriveService.logoutGoogle();
    isLoggedIn = false;
    userEmail = "Belum terhubung";
    isLoading = false;
    notifyListeners();
  }

  Future<bool> backupDatabase(File dbFile, {String trigger = 'manual'}) async {
    if (!isLoggedIn) {
      bool loginSukses = await login();
      if (!loginSukses) return false;
    }

    isLoading = true;
    notifyListeners();

    bool sukses = await GoogleDriveService.uploadBackupKeDrive(dbFile);

    // Catat ke backup_logs
    await DatabaseHelperNew.instance.backup.saveLog(
      type: 'google_drive',
      trigger: trigger,
      status: sukses ? 'success' : 'failed',
      fileRef: sukses ? 'kasir_kecil_backup_cloud.db' : null,
      fileSize: sukses ? await dbFile.length() : null,
      errorMsg: sukses ? null : 'Upload ke Google Drive gagal',
    );

    if (sukses) lastBackupTime = DateTime.now();

    isLoading = false;
    notifyListeners();
    return sukses;
  }

  Future<void> setFrequency(String freq) async {
    backupFrequency = freq;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyFrequency, freq);
    notifyListeners();
  }
}
