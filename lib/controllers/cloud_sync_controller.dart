// lib/controllers/cloud_sync_controller.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kasir_kecil/database/database_helper.dart';
import 'package:kasir_kecil/services/remote/google_drive_service.dart';

class CloudSyncController extends ChangeNotifier {
  bool isLoggedIn = false;
  bool isLoading = false;
  String userEmail = "Belum terhubung";
  String? _googleUid; // ← TAMBAH: simpan UID untuk enkripsi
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

    final prefs = await SharedPreferences.getInstance();
    backupFrequency = prefs.getString(_keyFrequency) ?? '1x sehari';
    autoBackupEnabled = prefs.getBool(_keyAutoBackup) ?? true;

    final account = await GoogleDriveService.cekLoginSenyap();
    if (account != null) {
      isLoggedIn = true;
      userEmail = account.email;
      _googleUid = account.id; // ← simpan UID
    } else {
      isLoggedIn = false;
      userEmail = "Belum terhubung";
      _googleUid = null;
    }

    isLoading = false;
    notifyListeners();
  }

  Future<void> setAutoBackupEnabled(bool enabled) async {
    autoBackupEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyAutoBackup, enabled);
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
      _googleUid = account.id; // ← simpan UID setelah login
      isLoading = false;
      notifyListeners();
      return true;
    } else {
      isLoggedIn = false;
      userEmail = "Belum terhubung";
      _googleUid = null;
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
    _googleUid = null; // ← bersihkan UID saat logout
    isLoading = false;
    notifyListeners();
  }

  // ─────────────────────────────────────────────────────────
  // BACKUP DATABASE — TERENKRIPSI
  // ─────────────────────────────────────────────────────────

  /// Backup database ke Google Drive dengan enkripsi AES-256.
  /// Kunci enkripsi berasal dari Google UID pengguna.
  Future<bool> backupDatabase({String trigger = 'manual'}) async {
    if (!isLoggedIn) {
      final loginSukses = await login();
      if (!loginSukses) return false;
    }

    // Pastikan UID tersedia
    if (_googleUid == null || _googleUid!.isEmpty) {
      print("❌ Google UID tidak tersedia untuk enkripsi.");
      return false;
    }

    // isLoading = true;
    notifyListeners();

    // ← PERUBAHAN UTAMA: pakai uploadBackupTerenkripsi, bukan uploadBackupKeDrive
    final sukses = await GoogleDriveService.uploadBackupTerenkripsi(
      _googleUid!,
    );

    await DatabaseHelperNew.instance.backup.saveLog(
      type: 'google_drive',
      trigger: trigger,
      status: sukses ? 'success' : 'failed',
      fileRef: sukses ? 'kasir_kecil_backup_cloud.enc' : null,
      errorMsg: sukses ? null : 'Upload terenkripsi ke Google Drive gagal',
    );

    if (sukses) lastBackupTime = DateTime.now();

    isLoading = false;
    notifyListeners();
    return sukses;
  }

  /// Getter UID untuk dipakai komponen lain (misal: restore)
  String? get googleUid => _googleUid;

  Future<void> setFrequency(String freq) async {
    backupFrequency = freq;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyFrequency, freq);
    notifyListeners();
  }
}
