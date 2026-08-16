// lib/screens/setting/setting_screen.dart

import 'package:flutter/material.dart';
import 'package:kasir_kecil/controllers/cloud_sync_controller.dart';
import 'package:provider/provider.dart';
import 'package:kasir_kecil/controllers/app_setting_controller.dart';
import 'package:kasir_kecil/utils/printer_manager.dart';
import 'package:kasir_kecil/widgets/card.dart';
import 'package:kasir_kecil/widgets/header.dart';
import 'edit_profil_toko_screen.dart';
import 'package:kasir_kecil/services/local/notification_service.dart';
import 'printer_screen.dart';
import 'backup_data_screen.dart';
import 'security_screen.dart';
import 'notifcation_screen.dart';
import 'default_payment_screen.dart'; // Import screen default pembayaran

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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppSettingController>().loadAllSettings();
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
    final controller = context.watch<AppSettingController>();
    final cloudSync = context.watch<CloudSyncController>();

    final bool isLoggedIn = cloudSync.isLoggedIn;
    final String profileTitle = isLoggedIn
        ? cloudSync.userEmail
        : 'Belum Terhubung';
    final String profileSubtitle = isLoggedIn
        ? 'Terhubung dengan Google Drive'
        : 'Ketuk untuk sinkronisasi akun Google';

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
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

            Expanded(
              child: ListenableBuilder(
                listenable: controller,
                builder: (context, child) {
                  if (controller.isLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  // final hasGoogleAccount =
                  //     controller.googleAccountEmail.isNotEmpty;
                  // final profileTitle = hasGoogleAccount
                  //     ? controller.googleAccountName
                  //     : 'Belum Terhubung';
                  // final profileSubtitle = hasGoogleAccount
                  //     ? controller.googleAccountEmail
                  //     : 'Ketuk untuk sinkronisasi akun Google';

                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 12.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ... isi sama persis seperti sebelumnya ...
                        // (BaseProductCard profile, TOKO, KEAMANAN, dll.)

                        // PROFILE
                        BaseProductCard(
                          title: profileTitle,
                          subtitle: profileSubtitle,
                          leadingIcon: Icons.account_circle_outlined,
                          leadingIconColor: isLoggedIn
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

                        // TOKO
                        _buildSectionTitle('TOKO & TRANSAKSI', colorScheme),
                        _buildSettingTile(
                          colorScheme: colorScheme,
                          icon: Icons.storefront,
                          title: 'Profil toko',
                          subtitle: controller.storeName,
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const EditProfilTokoScreen(),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 6),

                        // ── TAMBAHKAN TILE DEFAULT PEMBAYARAN DI SINI ──
                        _buildSettingTile(
                          colorScheme: colorScheme,
                          icon: Icons.payment,
                          title: 'Default Pembayaran',
                          subtitle:
                              'Metode utama: ${controller.defaultPaymentMethodName.toUpperCase()}',
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const DefaultPaymentSettingScreen(),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 24),

                        // KEAMANAN & DATA
                        _buildSectionTitle('KEAMANAN & DATA', colorScheme),
                        _buildSettingTile(
                          colorScheme: colorScheme,
                          icon: Icons.lock_outline,
                          title: 'Keamanan',
                          subtitle: controller.appLockEnabled
                              ? 'App Lock Aktif (${controller.appLockTimeoutMins} m)'
                              : 'App lock, timeout, log aktivitas',
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const SecurityScreen(),
                              ),
                            );
                          },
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
                                builder: (context) =>
                                    const NotificationScreen(),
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

                        // PERANGKAT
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

                        // // APLIKASI
                        // _buildSectionTitle('APLIKASI', colorScheme),
                        // _buildSettingTile(
                        //   colorScheme: colorScheme,
                        //   icon: Icons.tune,
                        //   title: 'Preferensi aplikasi',
                        //   subtitle:
                        //       'Format: ${controller.dateFormat} | Mata Uang: ${controller.currencySymbol}',
                        //   onTap: () {},
                        // ),
                        // const SizedBox(height: 40),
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
                        // ... tombol test notif ...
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

  // Widget helpers tetap sama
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
