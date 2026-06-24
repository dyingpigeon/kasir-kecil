import 'package:flutter/material.dart';
import 'package:kasir_kecil/utils/printer_manager.dart';
import 'package:kasir_kecil/widgets/card.dart';
import 'package:kasir_kecil/widgets/header.dart'; // 🔴 Import CustomHeader kamu
import 'printer_screen.dart';
import 'backup_data_screen.dart';

class SettingScreen extends StatefulWidget {
  const SettingScreen({super.key});

  @override
  State<SettingScreen> createState() => _SettingScreenState();
}

class _SettingScreenState extends State<SettingScreen> {
  bool _isPrinterConnected = false;

  @override
  void initState() {
    super.initState();
    _checkPrinterStatus();
  }

  void _checkPrinterStatus() {
    setState(() {
      _isPrinterConnected = PrinterManager.isConnected;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // ==========================================
            // ZONA 1: CUSTOM HEADER (STIKY/DIAM)
            // ==========================================
            Padding(
              padding: const EdgeInsets.only(
                left: 16.0,
                right: 16.0,
                top: 8.0,
                bottom: 4.0,
              ),
              child: CustomHeader(
                title: "Setting",
                subtitle:
                    "Preferensi & konfigurasi aplikasi", // Bisa disesuaikan statis/dinamis
                actionButton: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: () {},
                      icon: Icon(
                        Icons.pause_circle_filled,
                        color: colorScheme.onSurfaceVariant.withOpacity(0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ==========================================
            // ZONA UTAMA: DAFTAR PENGATURAN (SCROLLABLE)
            // ==========================================
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 12.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // MENGGUNAKAN BASE CARD UNTUK PROFIL
                    BaseProductCard(
                      title: 'Muhammad Farhan',
                      subtitle: 'farhan@gmail.com',
                      leadingIcon:
                          Icons.account_circle_outlined, // 💡 Tambahkan ini
                      leadingIconColor: colorScheme.primary, // 💡 Tambahkan ini
                      trailing: Icon(
                        Icons.chevron_right,
                        color: colorScheme.onSurfaceVariant.withOpacity(0.5),
                      ),
                      onTap: () {},
                    ),
                    const SizedBox(height: 24),

                    _buildSectionTitle('TOKO', colorScheme),
                    _buildSettingTile(
                      colorScheme: colorScheme,
                      icon: Icons.storefront,
                      title: 'Profil toko',
                      subtitle: 'Nama, alamat, logo struk',
                      onTap: () {},
                    ),
                    const SizedBox(height: 24),

                    _buildSectionTitle('KEAMANAN & DATA', colorScheme),
                    _buildSettingTile(
                      colorScheme: colorScheme,
                      icon: Icons.lock_outline,
                      title: 'Keamanan',
                      subtitle: 'App lock, timeout, log aktivitas',
                      onTap: () {},
                    ),
                    const SizedBox(height: 6),
                    _buildSettingTile(
                      colorScheme: colorScheme,
                      icon: Icons.notifications_none,
                      title: 'Notifikasi',
                      subtitle: 'Stok rendah, tutup buku',
                      onTap: () {},
                    ),
                    const SizedBox(height: 6),
                    _buildSettingTile(
                      colorScheme: colorScheme,
                      icon: Icons.cloud_upload_outlined,
                      title: 'Backup & data',
                      subtitle: 'Jadwal backup, riwayat Cloud',
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const BackupDataScreen(),
                          ),
                        );
                        _checkPrinterStatus();
                      },
                    ),
                    const SizedBox(height: 24),

                    _buildSectionTitle('PERANGKAT', colorScheme),
                    _buildSettingTile(
                      colorScheme: colorScheme,
                      icon: Icons.print_outlined,
                      title: 'Printer',
                      subtitle: _isPrinterConnected
                          ? 'Printer Kasir 58mm - terhubung'
                          : 'Belum terhubung',
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const PrinterScreen(),
                          ),
                        );
                        _checkPrinterStatus();
                      },
                    ),
                    const SizedBox(height: 24),

                    _buildSectionTitle('APLIKASI', colorScheme),
                    _buildSettingTile(
                      colorScheme: colorScheme,
                      icon: Icons.tune,
                      title: 'Preferensi aplikasi',
                      subtitle: 'Format tanggal & waktu',
                      onTap: () {},
                    ),
                    const SizedBox(height: 40),

                    Center(
                      child: Text(
                        'Kasir Digital Padeharang - v1.0.0',
                        style: TextStyle(
                          color: colorScheme.onSurfaceVariant.withOpacity(0.5),
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          color: colorScheme.onSurfaceVariant.withOpacity(0.6),
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildSettingTile({
    required ColorScheme colorScheme,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return BaseProductCard(
      title: title,
      subtitle: subtitle,
      leadingIcon: icon,
      leadingIconColor: colorScheme.primary,
      trailing: Icon(
        Icons.chevron_right,
        color: colorScheme.onSurfaceVariant.withOpacity(0.4),
      ),
      onTap: onTap,
    );
  }
}
