import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:kasir_kecil/screens/main_navigation.dart';
import 'package:kasir_kecil/services/local/backup_service.dart';
import 'package:kasir_kecil/database/core/database_core.dart'; // Sesuaikan path jika berbeda

// Enum untuk pilihan restore (dicopas dari BackupDataScreen)
enum RestoreOption { auto, file, cloud }

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final PageController _pageController = PageController();
  final BackupService _backupService = BackupService();

  bool _isChecking = true;
  bool _isLoadingRestore = false;

  @override
  void initState() {
    super.initState();
    _checkIsFirstTime();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  // ─── 1. PENGECEKAN DATABASE ──────────────────────────────────────────────
  Future<void> _checkIsFirstTime() async {
    try {
      final db = await DatabaseCore.instance.database;
      final result = await db.rawQuery(
        'SELECT COUNT(*) as count FROM daily_sessions',
      );
      final count = (result.first['count'] as num?)?.toInt() ?? 0;

      if (count > 0) {
        // Jika sudah pernah dipakai (ada sesi), langsung masuk ke Kasir
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MainNavigation()),
        );
      } else {
        // Jika kosong (first time), hentikan loading dan tampilkan onboarding
        setState(() {
          _isChecking = false;
        });
      }
    } catch (e) {
      // Jika terjadi error (misal tabel belum terbuat sempurna), anggap first time
      setState(() {
        _isChecking = false;
      });
    }
  }

  void _showSnackBar(String message, bool isSuccess) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isSuccess ? Colors.green : Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // ─── 2. LOGIKA RESTORE COPAS DARI SETTING ──────────────────────────────
  Future<void> _handleRestore() async {
    final option = await _showRestoreOptionsDialog();
    if (option == null) return;

    switch (option) {
      case RestoreOption.auto:
        await _confirmAndRestoreAuto();
        break;
      case RestoreOption.file:
        await _confirmAndRestoreFile();
        break;
      case RestoreOption.cloud:
        _showPlaceholderDialog();
        break;
    }
  }

  Future<RestoreOption?> _showRestoreOptionsDialog() async {
    return showDialog<RestoreOption>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pilih Metode Restore'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.restore),
              title: const Text('Auto Restore'),
              subtitle: const Text('Restore dari backup internal otomatis'),
              onTap: () => Navigator.pop(context, RestoreOption.auto),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.folder_open),
              title: const Text('Pilih File Sendiri'),
              subtitle: const Text('Pilih file backup dari penyimpanan'),
              onTap: () => Navigator.pop(context, RestoreOption.file),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.cloud_download),
              title: const Text('Restore dari Cloud'),
              subtitle: const Text('(Segera hadir)'),
              onTap: () => Navigator.pop(context, RestoreOption.cloud),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmAndRestoreAuto() async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Restore Data Otomatis?"),
        content: const Text(
          "Aplikasi akan mencari file backup lokal terakhir Anda. Lanjutkan?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Batal"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              "Ya, Restore",
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await _restoreAuto();
  }

  Future<void> _restoreAuto() async {
    setState(() => _isLoadingRestore = true);
    bool sukses = await _backupService.restoreLokal();
    setState(() => _isLoadingRestore = false);

    if (sukses) {
      _showSnackBar("Restore data sukses!", true);
      _masukKeAplikasi();
      return;
    }

    final bool? pilihManual = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("File backup tidak ditemukan"),
        content: const Text(
          "Tidak ada file backup di penyimpanan internal aplikasi.\n\n"
          "Apakah kamu ingin memilih file backup dari folder Downloads atau penyimpanan lain?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Batal"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Pilih File"),
          ),
        ],
      ),
    );

    if (pilihManual == true) {
      await _restoreFromFilePicker();
    } else {
      _showSnackBar("Restore dibatalkan.", false);
    }
  }

  Future<void> _confirmAndRestoreFile() async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Pilih File Backup?"),
        content: const Text(
          "Anda akan memilih file backup dari penyimpanan. Lanjutkan?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Batal"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Pilih File"),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await _restoreFromFilePicker();
  }

  Future<void> _restoreFromFilePicker() async {
    FilePickerResult? result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['kkcil', 'kkcl', 'db', 'sqlite', 'backup'],
    );

    if (!mounted) return;

    if (result != null && result.files.single.path != null) {
      String filePath = result.files.single.path!;
      String extension = filePath.split('.').last.toLowerCase();

      if (['db', 'sqlite', 'backup', 'kkcl', 'kkcil'].contains(extension)) {
        setState(() => _isLoadingRestore = true);
        bool sukses = await _backupService.restoreFromFile(filePath);
        setState(() => _isLoadingRestore = false);

        if (sukses) {
          _showSnackBar("Restore data sukses!", true);
          await Future.delayed(const Duration(milliseconds: 500));
          _masukKeAplikasi();
        } else {
          _showSnackBar(
            "Gagal memulihkan data. Pastikan file backup valid.",
            false,
          );
        }
      } else {
        _showSnackBar("Format file tidak didukung.", false);
      }
    } else {
      _showSnackBar("Restore dibatalkan.", false);
    }
  }

  void _showPlaceholderDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Fitur Restore dari Cloud"),
        content: const Text(
          "Anda dapat memulihkan file dari cloud nanti melalui menu Pengaturan setelah masuk ke aplikasi.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  // ─── 3. FUNGSI NAVIGASI UTAMA ────────────────────────────────────────────
  void _masukKeAplikasi() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainNavigation()),
    );
  }

  // ─── 4. UI SPLASH SCREEN & ONBOARDING ────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (_isChecking) {
      return Scaffold(
        backgroundColor: colorScheme.surface,
        body: Center(
          child: CircularProgressIndicator(color: colorScheme.primary),
        ),
      );
    }

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: Stack(
          children: [
            PageView(
              controller: _pageController,
              physics:
                  const NeverScrollableScrollPhysics(), // Kunci agar tidak bisa diswipe manual
              children: [
                _buildWelcomeScreen(colorScheme),
                _buildRestorePromptScreen(colorScheme),
              ],
            ),

            // Loading Overlay jika sedang proses restore file
            if (_isLoadingRestore)
              Container(
                color: Colors.black45,
                child: const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // Halaman 1: Selamat Datang
  Widget _buildWelcomeScreen(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Spacer(),
          Icon(Icons.storefront, size: 100, color: colorScheme.primary),
          const SizedBox(height: 32),
          Text(
            "Selamat Datang di POS Padeharang",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            "Kelola transaksi, stok, dan laporan toko Anda dengan mudah dan cepat.",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: colorScheme.onSurfaceVariant),
          ),
          const Spacer(),
          Align(
            alignment: Alignment.bottomRight,
            child: ElevatedButton(
              onPressed: () {
                _pageController.nextPage(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "Mulai",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Halaman 2: Pertanyaan Restore
  Widget _buildRestorePromptScreen(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          Icon(Icons.restore, size: 80, color: colorScheme.primary),
          const SizedBox(height: 32),
          Text(
            "Sudah pernah pakai aplikasi ini?",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            "Jika Anda memiliki file backup sebelumnya, Anda dapat memulihkannya sekarang untuk mengembalikan data toko Anda.",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: colorScheme.onSurfaceVariant),
          ),
          const Spacer(),

          // Tombol YA
          ElevatedButton(
            onPressed: _handleRestore,
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              "Ya, pulihkan data saya",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 16),

          // Tombol TIDAK
          OutlinedButton(
            onPressed: _masukKeAplikasi,
            style: OutlinedButton.styleFrom(
              foregroundColor: colorScheme.onSurface,
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: BorderSide(color: colorScheme.outline),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              "Tidak, saya pengguna baru",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
