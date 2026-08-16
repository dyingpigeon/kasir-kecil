import 'dart:io';
import 'package:flutter/material.dart';
import 'package:kasir_kecil/screens/kasir/kasir_screen.dart';
import 'package:kasir_kecil/screens/main_navigation.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'package:file_picker/file_picker.dart';
import 'backup_history_screen.dart';
import 'package:kasir_kecil/services/local/backup_service.dart';
import 'package:kasir_kecil/controllers/cloud_sync_controller.dart';

// Enum untuk pilihan restore
enum RestoreOption { auto, file, cloud }

class BackupDataScreen extends StatefulWidget {
  const BackupDataScreen({super.key});

  @override
  State<BackupDataScreen> createState() => _BackupDataScreenState();
}

class _BackupDataScreenState extends State<BackupDataScreen> {
  String frequency = '2x sehari';
  final BackupService _backupService = BackupService();
  late final CloudSyncController _cloudController;
  bool _autoBackupEnabled = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _cloudController = context.read<CloudSyncController>();
    _autoBackupEnabled = _cloudController.autoBackupEnabled;
    frequency = _cloudController.backupFrequency;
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

  Future<void> _handleLoginLogout() async {
    if (_cloudController.isLoggedIn) {
      await _cloudController.logout();
      _showSnackBar("Koneksi Google Drive diputus.", false);
    } else {
      bool sukses = await _cloudController.login();
      if (sukses) {
        _showSnackBar("Berhasil terhubung ke Google Drive!", true);
      }
    }
  }

  Future<void> _handleLocalBackup() async {
    bool sukses = await _backupService.backupLokal(trigger: 'manual');
    if (sukses) {
      _showSnackBar(
        "Backup lokal sukses (Tersimpan di Internal & Downloads/Kasir Kecil/)!",
        true,
      );
    } else {
      _showSnackBar("Backup lokal gagal.", false);
    }
  }

  Future<void> _handleCloudBackup() async {
    if (!_cloudController.isLoggedIn) {
      _showSnackBar(
        "Silakan hubungkan akun Google Drive terlebih dahulu!",
        false,
      );
      return;
    }

    File? dbFile = await _backupService.getActiveDatabaseFile();
    if (dbFile == null) {
      _showSnackBar("File database utama tidak ditemukan.", false);
      return;
    }

    _showSnackBar(
      "Backup ke Google Drive sedang berjalan di latar belakang...",
      true,
    );

    unawaited(
      _cloudController.backupDatabase().then((sukses) {
        if (!mounted) return;
        if (sukses) {
          _showSnackBar("✅ Backup ke Google Drive selesai!", true);
        } else {
          _showSnackBar("❌ Gagal mengunggah ke Google Drive.", false);
        }
      }),
    );
  }

  // ─── RESTORE UTAMA ──────────────────────────────────────────────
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

  // ─── DIALOG PILIHAN METODE RESTORE ─────────────────────────────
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

  // ─── AUTO RESTORE ──────────────────────────────────────────────
  Future<void> _confirmAndRestoreAuto() async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Restore Data Otomatis?"),
        content: const Text(
          "Data transaksi saat ini akan digantikan oleh data dari file backup internal. Lanjutkan?",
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
    setState(() => _isLoading = true);
    bool sukses = await _backupService.restoreLokal();
    setState(() => _isLoading = false);

    if (sukses) {
      _showSnackBar("Restore data sukses! Harap restart aplikasi.", true);
      return;
    }

    // Jika gagal, tawarkan pilih file manual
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

  // ─── RESTORE DARI FILE PILIHAN USER ────────────────────────────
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
      allowedExtensions: ['kkcil', 'kkcl'],
      initialDirectory: '/storage/emulated/0/Download/Kasir Kecil',
      dialogTitle: 'Pilih file backup',
    );

    if (!mounted) return;

    if (result != null && result.files.single.path != null) {
      String filePath = result.files.single.path!;
      String extension = filePath.split('.').last.toLowerCase();

      if (['db', 'sqlite', 'backup', 'kkcl', 'kkcil'].contains(extension)) {
        setState(() => _isLoading = true);
        bool sukses = await _backupService.restoreFromFile(filePath);
        setState(() => _isLoading = false);

        if (sukses) {
          _showSnackBar("Restore data sukses! Harap restart aplikasi.", true);
          await Future.delayed(const Duration(milliseconds: 800));

          if (!mounted) return;

          // Hapus SELURUH tumpukan halaman dan buka kembali dari awal (Splash/Root)
          // Sesuaikan `SplashScreen()` dengan class halaman pertama/utama aplikasi Anda
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (context) => const MainNavigation(),
            ), // atau MainScreen()
            (route) => false, // Ini menghapus semua route lama dari memori
          );
        } else {
          _showSnackBar(
            "Gagal memulihkan data. Pastikan file backup valid dan tidak korup.",
            false,
          );
        }
      } else {
        _showSnackBar(
          "Format file tidak didukung. Pilih file .db, .sqlite, atau .backup",
          false,
        );
      }
    } else {
      _showSnackBar("Restore dibatalkan.", false);
    }
  }

  // ─── PLACEHOLDER RESTORE DARI CLOUD ────────────────────────────
  void _showPlaceholderDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Fitur Restore dari Cloud"),
        content: const Text(
          "Fitur ini akan segera hadir.\n\n"
          "Anda akan diminta login ke akun Google Drive untuk mengakses backup cloud.",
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

  // ─── BUILD ───────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final backgroundColor = colorScheme.surface;
    final cardColor = colorScheme.surface;
    final primaryColor = colorScheme.primary;

    return Consumer<CloudSyncController>(
      builder: (context, cloud, child) {
        return Scaffold(
          appBar: AppBar(
            elevation: 0,
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back_ios_new,
                size: 18,
                color: colorScheme.onSurface,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              "Backup & Data",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            centerTitle: true,
          ),
          body: cloud.isLoading || _isLoading
              ? Center(child: CircularProgressIndicator(color: primaryColor))
              : ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  children: [
                    Text(
                      'AKUN CLOUD STORAGE',
                      style: TextStyle(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ── KARTU RINGKASAN DATA ACCOUNT ──
                    InkWell(
                      onTap: cloud.isLoading ? null : _handleLoginLogout,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 45,
                              height: 45,
                              decoration: BoxDecoration(
                                color: cloud.isLoggedIn
                                    ? colorScheme.primaryContainer
                                    : colorScheme.outlineVariant.withOpacity(
                                        0.5,
                                      ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.cloud_queue_outlined,
                                color: cloud.isLoggedIn
                                    ? colorScheme.onPrimaryContainer
                                    : colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    cloud.isLoggedIn
                                        ? cloud.userEmail
                                        : 'Belum terhubung',
                                    style: TextStyle(
                                      color: colorScheme.onSurface,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    cloud.isLoggedIn
                                        ? 'Aktif · appdata folder'
                                        : 'Nonaktif · cloud tidak aktif',
                                    style: TextStyle(
                                      color: colorScheme.onSurfaceVariant,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    Text(
                      'JADWAL BACKUP OTOMATIS',
                      style: TextStyle(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      value: _autoBackupEnabled,
                      onChanged: (val) {
                        setState(() => _autoBackupEnabled = val);
                        _cloudController.setAutoBackupEnabled(val);
                      },
                      title: const Text('Backup Otomatis'),
                      subtitle: const Text(
                        'Jalankan backup saat aplikasi dibuka',
                      ),
                    ),

                    // ── PANEL FREKUENSI DAN TIME TILE ──
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'FREKUENSI CLOUD BACKUP',
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              _buildFrequencyButton(
                                '1x sehari',
                                colorScheme,
                                primaryColor,
                              ),
                              const SizedBox(width: 8),
                              _buildFrequencyButton(
                                '1x seminggu',
                                colorScheme,
                                primaryColor,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'JADWAL SINKRONISASI',
                                style: TextStyle(
                                  color: colorScheme.onSurfaceVariant,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: colorScheme.outlineVariant,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'Backup otomatis berjalan saat aplikasi dibuka, sesuai frekuensi yang dipilih.',
                                  style: TextStyle(
                                    color: colorScheme.onSurfaceVariant,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // ── ACTION BUTTON GROUP ──
                    _buildActionButton(
                      icon: Icons.history,
                      label: "Lihat riwayat backup",
                      cardColor: cardColor,
                      colorScheme: colorScheme,
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const BackupHistoryScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    _buildActionButton(
                      icon: Icons.phone_android,
                      label: "Backup lokal sekarang (2 tempat)",
                      cardColor: cardColor,
                      colorScheme: colorScheme,
                      onPressed: _handleLocalBackup,
                    ),
                    const SizedBox(height: 6),
                    _buildActionButton(
                      icon: Icons.cloud_upload_outlined,
                      label: "Backup cloud sekarang (Google Drive)",
                      cardColor: cardColor,
                      colorScheme: colorScheme,
                      onPressed: _handleCloudBackup,
                      iconColor: Colors.orange,
                    ),
                    const SizedBox(height: 6),
                    _buildActionButton(
                      icon: Icons.download_outlined,
                      label: "Restore data",
                      cardColor: cardColor,
                      colorScheme: colorScheme,
                      onPressed: _handleRestore,
                    ),
                    const SizedBox(height: 24),

                    // ── DESKRIPSI FOOTER ──
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Text(
                        'Pencadangan Cloud disimpan di folder aman terisolasi milik Google Drive. File tidak akan terlihat di halaman utama Drive demi mencegah file terhapus secara tidak sengaja.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color cardColor,
    required ColorScheme colorScheme,
    required VoidCallback? onPressed,
    Color? iconColor,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: cardColor,
        foregroundColor: colorScheme.onSurface,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        alignment: Alignment.centerLeft,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colorScheme.outlineVariant.withOpacity(0.5)),
        ),
        elevation: 0,
      ),
      icon: Icon(icon, size: 20, color: iconColor ?? colorScheme.onSurface),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: colorScheme.onSurface,
        ),
      ),
    );
  }

  Widget _buildFrequencyButton(
    String label,
    ColorScheme colorScheme,
    Color primaryColor,
  ) {
    bool isSelected = frequency == label;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          color: isSelected
              ? colorScheme.onPrimary
              : colorScheme.onSurfaceVariant,
          fontSize: 13,
        ),
      ),
      selected: isSelected,
      selectedColor: primaryColor,
      backgroundColor: Colors.transparent,
      showCheckmark: false,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? primaryColor : colorScheme.outlineVariant,
        ),
      ),
      onSelected: (bool selected) {
        if (selected) {
          setState(() => frequency = label);
          _cloudController.setFrequency(label);
        }
      },
    );
  }
}
