import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'backup_history_screen.dart';
import 'package:kasir_kecil/utils/backup_service.dart';
import 'package:kasir_kecil/utils/google_drive_service.dart';

class BackupDataScreen extends StatefulWidget {
  const BackupDataScreen({super.key});

  @override
  State<BackupDataScreen> createState() => _BackupDataScreenState();
}

class _BackupDataScreenState extends State<BackupDataScreen> {
  String frequency = '2x sehari';
  final BackupService _backupService = BackupService();
  bool _isLoading = false;
  GoogleSignInAccount? _akunGoogle;

  @override
  void initState() {
    super.initState();
    _cekLoginGoogle();
  }

  Future<void> _cekLoginGoogle() async {
    final akun = await GoogleDriveService.cekLoginSenyap();
    if (mounted) {
      setState(() {
        _akunGoogle = akun;
      });
    }
  }

  void _showSnackBar(String message, bool isSuccess) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isSuccess ? Colors.green : Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _handleLoginLogout() async {
    setState(() => _isLoading = true);
    if (_akunGoogle == null) {
      final akunBaru = await GoogleDriveService.loginGoogle();
      setState(() => _akunGoogle = akunBaru);
      if (akunBaru != null) {
        _showSnackBar(
          "Berhasil terhubung ke Google Drive AppData Scope!",
          true,
        );
      }
    } else {
      await GoogleDriveService.logoutGoogle();
      setState(() => _akunGoogle = null);
      _showSnackBar("Koneksi Google Drive diputus.", false);
    }
    setState(() => _isLoading = false);
  }

  Future<void> _handleLocalBackup() async {
    setState(() => _isLoading = true);
    bool sukses = await _backupService.backupLokal();
    setState(() => _isLoading = false);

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
    if (_akunGoogle == null) {
      _showSnackBar(
        "Silakan hubungkan akun Google Drive terlebih dahulu!",
        false,
      );
      return;
    }

    setState(() => _isLoading = true);
    File? dbFile = await _backupService.getActiveDatabaseFile();

    if (dbFile != null) {
      bool suksesCloud = await GoogleDriveService.uploadBackupKeDrive(dbFile);
      setState(() => _isLoading = false);

      if (suksesCloud) {
        _showSnackBar("Backup ke Cloud Google Drive (AppData) Berhasil!", true);
      } else {
        _showSnackBar("Gagal mengunggah cadangan ke Google Drive.", false);
      }
    } else {
      setState(() => _isLoading = false);
      _showSnackBar("File database utama tidak ditemukan.", false);
    }
  }

  Future<void> _handleRestore() async {
    bool? konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Restore Data?"),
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

    if (konfirmasi != true) return;

    setState(() => _isLoading = true);
    bool sukses = await _backupService.restoreLokal();
    setState(() => _isLoading = false);

    if (sukses) {
      _showSnackBar(
        "Restore data dari internal rumah aplikasi sukses! Harap restart aplikasi.",
        true,
      );
    } else {
      _showSnackBar(
        "Gagal memulihkan data. File backup tidak ditemukan.",
        false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final backgroundColor = colorScheme.surface;
    final cardColor = colorScheme.surfaceContainerHighest;
    final primaryColor = colorScheme.primary;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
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
      body: _isLoading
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

                // ── KARTU RINGKASAN DATA ACCOUNT (Gaya ProdukDetailScreen) ──
                InkWell(
                  onTap: _isLoading ? null : _handleLoginLogout,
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
                            color: _akunGoogle != null
                                ? colorScheme.primaryContainer
                                : colorScheme.outlineVariant.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.cloud_queue_outlined,
                            color: _akunGoogle != null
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
                                _akunGoogle != null
                                    ? _akunGoogle!.email
                                    : 'Belum terhubung',
                                style: TextStyle(
                                  color: colorScheme.onSurface,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Text(
                                    _akunGoogle != null ? 'Aktif' : 'Nonaktif',
                                    style: TextStyle(
                                      color: _akunGoogle != null
                                          ? Colors.green
                                          : Colors.red,
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    _akunGoogle != null
                                        ? ' · appdata folder'
                                        : ' · cloud tidak aktif',
                                    style: TextStyle(
                                      color: colorScheme.onSurfaceVariant,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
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
                              '00:00',
                              style: TextStyle(
                                color: colorScheme.onSurface,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // ── ACTION BUTTON GROUP (Disamakan 100% dengan tombol Tambah Batch) ──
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
                  iconColor: Colors.orange, // Penanda khusus aksi awan rahasia
                ),
                const SizedBox(height: 6),
                _buildActionButton(
                  icon: Icons.download_outlined,
                  label: "Restore data dari lokal",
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
        alignment:
            Alignment.centerLeft, // Teks rata kiri rapi sesuai estetika list
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16), // Radius 16 melengkung mulus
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
        setState(() {
          if (selected) frequency = label;
        });
      },
    );
  }
}
