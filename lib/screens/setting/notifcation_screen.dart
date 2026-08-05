// lib/screens/setting/notification_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kasir_kecil/controllers/app_setting_controller.dart';
import 'package:kasir_kecil/widgets/card.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final primaryColor = colorScheme.primary;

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
          "Notifikasi",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        centerTitle: true,
      ),

      body: Consumer<AppSettingController>(
        builder: (context, controller, child) {
          if (controller.isLoading) {
            return Center(
              child: CircularProgressIndicator(color: primaryColor),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── SECTION 1: STOK ──
                _buildSectionHeader(
                  context,
                  title: 'STOK',
                  subtitle: 'Pemberitahuan terkait kondisi stok produk',
                ),
                const SizedBox(height: 12),

                SwitchCard(
                  title: 'Stok Rendah',
                  subtitle:
                      'Notifikasi saat stok produk mencapai batas minimum',
                  value: controller.notifLowStock,
                  onChanged: _isSaving
                      ? null
                      : (v) => _toggleNotifLowStock(controller, v),
                ),
                const SizedBox(height: 12),

                InputCard(
                  icon: Icons.emergency_outlined,
                  label: 'BATAS MINIMUM STOK',
                  description: 'Berlaku untuk semua produk fisik',
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildThresholdInput(
                          context,
                          value: controller.lowStockThreshold,
                          onChanged: (value) {
                            if (value > 0) {
                              controller.updateLowStockThreshold(value);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'unit',
                          style: TextStyle(
                            color: colorScheme.onPrimaryContainer,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                SwitchCard(
                  title: 'Stok Habis',
                  subtitle: 'Notifikasi terpisah saat stok produk mencapai 0',
                  value: controller.notifOutOfStock,
                  onChanged: _isSaving
                      ? null
                      : (v) => _toggleNotifOutOfStock(controller, v),
                ),
                const SizedBox(height: 24),

                // ── SECTION 2: LAPORAN ──
                _buildSectionHeader(
                  context,
                  title: 'LAPORAN',
                  subtitle: 'Pengingat terkait laporan dan tutup buku',
                ),
                const SizedBox(height: 12),

                SwitchCard(
                  title: 'Reminder Tutup Buku',
                  subtitle:
                      'Muncul di akhir bulan untuk mengingatkan tutup buku',
                  value: controller.notifClosingReminder,
                  onChanged: _isSaving
                      ? null
                      : (v) => _toggleNotifClosingReminder(controller, v),
                ),
                const SizedBox(height: 12),

                InputCard(
                  icon: Icons.access_time,
                  label: 'JAM REMINDER MUNCUL',
                  description: 'Waktu notifikasi reminder tutup buku',
                  child: _buildTimePicker(
                    context,
                    value: controller.notifClosingTime,
                    onChanged: (time) =>
                        controller.updateNotifClosingTime(time),
                  ),
                ),
                const SizedBox(height: 24),

                // ── SECTION 3: SISTEM ──
                _buildSectionHeader(
                  context,
                  title: 'SISTEM',
                  subtitle: 'Notifikasi terkait sistem dan backup',
                ),
                const SizedBox(height: 12),

                SwitchCard(
                  title: 'Backup Gagal',
                  subtitle:
                      'Notifikasi jika proses auto-backup mengalami kegagalan',
                  value: controller.notifBackupFailed,
                  onChanged: _isSaving
                      ? null
                      : (v) => _toggleNotifBackupFailed(controller, v),
                ),
                const SizedBox(height: 24),

                // ── FOOTER INFO ──
                BaseProductCard(
                  content: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 20,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Perubahan pengaturan notifikasi akan langsung diterapkan',
                          style: TextStyle(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }

  // ─── SECTION HEADER ───
  Widget _buildSectionHeader(
    BuildContext context, {
    required String title,
    required String subtitle,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: colorScheme.onSurfaceVariant,
            fontSize: 13,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 12),
        ),
      ],
    );
  }

  // ─── THRESHOLD INPUT ───
  Widget _buildThresholdInput(
    BuildContext context, {
    required int value,
    required ValueChanged<int> onChanged,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      height: 48,
      decoration: BoxDecoration(
        border: Border.all(color: colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              Icons.remove,
              size: 20,
              color: colorScheme.onSurfaceVariant,
            ),
            onPressed: () {
              if (value > 1) onChanged(value - 1);
            },
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 40),
          ),
          Expanded(
            child: Text(
              value.toString(),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.add,
              size: 20,
              color: colorScheme.onSurfaceVariant,
            ),
            onPressed: () => onChanged(value + 1),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 40),
          ),
        ],
      ),
    );
  }

  // ─── TIME PICKER ───
  Widget _buildTimePicker(
    BuildContext context, {
    required String value,
    required ValueChanged<String> onChanged,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: () async {
        final parts = value.split(':');
        final currentTime = TimeOfDay(
          hour: int.parse(parts[0]),
          minute: int.parse(parts[1]),
        );

        final picked = await showTimePicker(
          context: context,
          initialTime: currentTime,
          builder: (context, child) {
            return Theme(
              data: Theme.of(context).copyWith(colorScheme: colorScheme),
              child: child!,
            );
          },
        );

        if (picked != null) {
          final formatted =
              '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
          onChanged(formatted);
        }
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: colorScheme.outlineVariant),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(Icons.alarm, size: 20, color: colorScheme.primary),
            const SizedBox(width: 12),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            const Spacer(),
            Icon(Icons.arrow_drop_down, color: colorScheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }

  // ─── TOGGLE METHODS ───
  Future<void> _toggleNotifLowStock(
    AppSettingController controller,
    bool value,
  ) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      await controller.toggleNotifLowStock(value);
      _showSnackBar(context, 'Pengaturan berhasil diperbarui', true);
    } catch (e) {
      _showSnackBar(context, 'Gagal memperbarui pengaturan', false);
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Future<void> _toggleNotifOutOfStock(
    AppSettingController controller,
    bool value,
  ) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      await controller.toggleNotifOutOfStock(value);
      _showSnackBar(context, 'Pengaturan berhasil diperbarui', true);
    } catch (e) {
      _showSnackBar(context, 'Gagal memperbarui pengaturan', false);
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Future<void> _toggleNotifBackupFailed(
    AppSettingController controller,
    bool value,
  ) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      await controller.toggleNotifBackupFailed(value);
      _showSnackBar(context, 'Pengaturan berhasil diperbarui', true);
    } catch (e) {
      _showSnackBar(context, 'Gagal memperbarui pengaturan', false);
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Future<void> _toggleNotifClosingReminder(
    AppSettingController controller,
    bool value,
  ) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      await controller.toggleNotifClosingReminder(value);
      _showSnackBar(
        context,
        value ? 'Reminder diaktifkan' : 'Reminder dinonaktifkan',
        true,
      );
    } catch (e) {
      _showSnackBar(context, 'Gagal memperbarui pengaturan', false);
    } finally {
      setState(() => _isSaving = false);
    }
  }

  // ─── SNACKBAR ───
  void _showSnackBar(BuildContext context, String message, bool isSuccess) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isSuccess ? Colors.green : Colors.red,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
