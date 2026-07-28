import 'dart:io';
import 'package:flutter/material.dart';
import 'package:kasir_kecil/services/remote/google_drive_service.dart'; // Sesuaikan path dengan letak file service kamu

class CloudSyncController extends ChangeNotifier {
  bool isLoggedIn = false;
  bool isLoading = false;
  String userEmail = "Belum terhubung";

  // Opsional: Untuk menyimpan waktu terakhir kali backup sukses dilakukan
  DateTime? lastBackupTime;

  CloudSyncController() {
    // Saat aplikasi pertama kali dibuka, langsung cek apakah ada sesi login senyap
    _initSilentLogin();
  }

  /// Mengecek sesi login yang sudah ada di background (tanpa memunculkan popup)
  Future<void> _initSilentLogin() async {
    isLoading = true;
    notifyListeners();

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

  /// Memunculkan popup login Google
  Future<bool> login() async {
    isLoading = true;
    notifyListeners();

    final account = await GoogleDriveService.loginGoogle();

    if (account != null) {
      isLoggedIn = true;
      userEmail = account.email;
      isLoading = false;
      notifyListeners();
      return true; // Sukses login
    } else {
      isLoggedIn = false;
      userEmail = "Belum terhubung";
      isLoading = false;
      notifyListeners();
      return false; // Gagal login
    }
  }

  /// Logout dari Google
  Future<void> logout() async {
    isLoading = true;
    notifyListeners();

    await GoogleDriveService.logoutGoogle();

    isLoggedIn = false;
    userEmail = "Belum terhubung";
    isLoading = false;

    notifyListeners();
  }

  /// Menjalankan proses backup ke Google Drive
  Future<bool> backupDatabase(File dbFile) async {
    // Pastikan login dulu sebelum mencoba backup
    if (!isLoggedIn) {
      bool loginSukses = await login();
      if (!loginSukses) return false;
    }

    isLoading = true;
    notifyListeners();

    // Panggil fungsi upload dari Service
    bool sukses = await GoogleDriveService.uploadBackupKeDrive(dbFile);

    if (sukses) {
      lastBackupTime = DateTime.now(); // Catat waktu sukses
    }

    isLoading = false;
    notifyListeners();

    return sukses;
  }
}
