import 'package:flutter/material.dart';
import 'package:kasir_kecil/screens/setting/notifcation_screen.dart';
import 'package:provider/provider.dart';
import 'package:kasir_kecil/utils/printer_manager.dart';
import 'package:kasir_kecil/widgets/card.dart';
import 'package:kasir_kecil/widgets/header.dart';
import 'package:kasir_kecil/controllers/app_setting_controller.dart'; // Sesuaikan path ini
import 'printer_screen.dart';
import 'backup_data_screen.dart';

import 'package:kasir_kecil/utils/notification_service.dart';

class SettingScreen extends StatefulWidget {
  const SettingScreen({super.key});

  @override
  State<SettingScreen> createState() => _SettingScreenState();
}

class _SettingScreenState extends State<SettingScreen> {
  bool _isPrinterConnected = false;

  // 💡 Deklarasi controller menggunakan late final
  late final AppSettingController _settingController;

  @override
  void initState() {
    super.initState();
    _checkPrinterStatus();

    // 💡 Inisialisasi data sesuai pola yang kamu inginkan
    _settingController = context.read<AppSettingController>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _settingController.loadAllSettings();
    });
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
                subtitle: "Preferensi & konfigurasi aplikasi",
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
              // 💡 Menggunakan Consumer untuk mendengarkan perubahan data secara spesifik
              child: Consumer<AppSettingController>(
                builder: (context, controller, child) {
                  if (controller.isLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final hasGoogleAccount =
                      controller.googleAccountEmail.isNotEmpty;
                  final profileTitle = hasGoogleAccount
                      ? controller.googleAccountName
                      : 'Belum Terhubung';
                  final profileSubtitle = hasGoogleAccount
                      ? controller.googleAccountEmail
                      : 'Ketuk untuk sinkronisasi akun Google';

                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 12.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BaseProductCard(
                          title: profileTitle,
                          subtitle: profileSubtitle,
                          leadingIcon: Icons.account_circle_outlined,
                          leadingIconColor: hasGoogleAccount
                              ? colorScheme.primary
                              : colorScheme.error,
                          trailing: Icon(
                            Icons.chevron_right,
                            color: colorScheme.onSurfaceVariant.withOpacity(
                              0.5,
                            ),
                          ),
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

                        _buildSectionTitle('TOKO', colorScheme),
                        _buildSettingTile(
                          colorScheme: colorScheme,
                          icon: Icons.storefront,
                          title: 'Profil toko',
                          subtitle: controller.storeName,
                          onTap: () {},
                        ),
                        const SizedBox(height: 24),

                        _buildSectionTitle('KEAMANAN & DATA', colorScheme),
                        _buildSettingTile(
                          colorScheme: colorScheme,
                          icon: Icons.lock_outline,
                          title: 'Keamanan',
                          subtitle: controller.appLockEnabled
                              ? 'App Lock Aktif (${controller.appLockTimeoutMins} m)'
                              : 'App lock, timeout, log aktivitas',
                          onTap: () {},
                        ),
                        const SizedBox(height: 6),
                        _buildSettingTile(
                          colorScheme: colorScheme,
                          icon: Icons.notifications_none,
                          title: 'Notifikasi',
                          subtitle:
                              'Stok rendah (<${controller.lowStockThreshold}), tutup buku (${controller.notifClosingTime})',
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => NotificationScreen(),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 6),
                        _buildSettingTile(
                          colorScheme: colorScheme,
                          icon: Icons.cloud_upload_outlined,
                          title: 'Backup & data',
                          subtitle:
                              'Frekuensi: ${controller.backupFrequency}x sehari (${controller.backupTime1} & ${controller.backupTime2})',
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
                          subtitle:
                              'Format: ${controller.dateFormat} | Mata Uang: ${controller.currencySymbol}',
                          onTap: () {},
                        ),
                        const SizedBox(height: 40),

                        Center(
                          child: Text(
                            'Kasir Digital ${controller.storeName} - v1.0.0',
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant.withOpacity(
                                0.5,
                              ),
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        ElevatedButton(
                          onPressed: () async {
                            final granted = await NotificationService.instance
                                .mintaIzinNotifikasi();
                            if (!granted) return;

                            final targetMenit = DateTime.now().add(
                              const Duration(minutes: 1),
                            );
                            await NotificationService.instance
                                .jadwalkanNotifikasiHarian(
                                  id: 888,
                                  judul: 'Waktunya Tutup Buku 📊',
                                  isi: 'Jangan lupa rekap transaksi hari ini.',
                                  jam: targetMenit.hour,
                                  menit: targetMenit.minute,
                                  type: NotificationType.closingReminder,
                                );

                            // Cek langsung apakah log sudah masuk
                            final riwayat = await NotificationService.instance
                                .getRiwayatNotifikasi();
                            print("📋 Total log sekarang: ${riwayat.length}");
                            for (final r in riwayat) {
                              print(
                                "  - ${r['title']}: ${r['message']} (${r['created_at']})",
                              );
                            }
                          },
                          child: const Text("Tes Jadwal + Cek Log"),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: () async {
                            final sekarang = DateTime.now();
                            final targetMenit = sekarang.add(
                              const Duration(minutes: 1),
                            );

                            await NotificationService.instance
                                .jadwalkanNotifikasiHarian(
                                  id: 888,
                                  judul: 'Tes Reminder Terjadwal',
                                  isi:
                                      'Ini notifikasi yang dijadwalkan 1 menit dari sekarang.',
                                  jam: targetMenit.hour,
                                  menit: targetMenit.minute,
                                  type: NotificationType.closingReminder,
                                );
                            print(
                              "✅ Jadwal dipasang untuk ${targetMenit.hour}:${targetMenit.minute}",
                            );
                          },
                          child: const Text("Tes Jadwal (1 menit lagi)"),
                        ),
                      ],
                    ),
                  );
                },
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
