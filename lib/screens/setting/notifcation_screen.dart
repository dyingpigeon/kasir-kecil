// lib/screens/setting/notification_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kasir_kecil/controllers/app_setting_controller.dart';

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
                // ── SECTION 1: NOTIFIKASI STOK ──
                _buildSectionHeader(
                  context,
                  title: 'STOK',
                  subtitle: 'Pemberitahuan terkait kondisi stok produk',
                ),
                const SizedBox(height: 12),

                _buildNotificationCard(
                  context,
                  title: 'Stok Rendah',
                  subtitle:
                      'Notifikasi saat stok produk mencapai batas minimum',
                  value: controller.notifLowStock,
                  onChanged: (value) => _toggleNotifLowStock(controller, value),
                ),
                const SizedBox(height: 12),

                // ── THRESHOLD STOK ──
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.emergency_outlined,
                            size: 20,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'BATAS MINIMUM STOK',
                                  style: TextStyle(
                                    color: colorScheme.onSurfaceVariant,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Berlaku untuk semua produk fisik',
                                  style: TextStyle(
                                    color: colorScheme.onSurfaceVariant,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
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
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                _buildNotificationCard(
                  context,
                  title: 'Stok Habis',
                  subtitle: 'Notifikasi terpisah saat stok produk mencapai 0',
                  value: controller.notifOutOfStock,
                  onChanged: (value) =>
                      _toggleNotifOutOfStock(controller, value),
                ),
                const SizedBox(height: 24),

                // ── SECTION 2: LAPORAN ──
                _buildSectionHeader(
                  context,
                  title: 'LAPORAN',
                  subtitle: 'Pengingat terkait laporan dan tutup buku',
                ),
                const SizedBox(height: 12),

                _buildNotificationCard(
                  context,
                  title: 'Reminder Tutup Buku',
                  subtitle:
                      'Muncul di akhir bulan untuk mengingatkan tutup buku',
                  value: controller.notifClosingReminder,
                  onChanged: (value) =>
                      _toggleNotifClosingReminder(controller, value),
                ),
                const SizedBox(height: 12),

                // ── JAM REMINDER ──
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.access_time,
                            size: 20,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'JAM REMINDER MUNCUL',
                                  style: TextStyle(
                                    color: colorScheme.onSurfaceVariant,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Waktu notifikasi reminder tutup buku',
                                  style: TextStyle(
                                    color: colorScheme.onSurfaceVariant,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildTimePicker(
                        context,
                        value: controller.notifClosingTime,
                        onChanged: (time) =>
                            controller.updateNotifClosingTime(time),
                      ),
                    ],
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

                _buildNotificationCard(
                  context,
                  title: 'Backup Gagal',
                  subtitle:
                      'Notifikasi jika proses auto-backup mengalami kegagalan',
                  value: controller.notifBackupFailed,
                  onChanged: (value) =>
                      _toggleNotifBackupFailed(controller, value),
                ),
                const SizedBox(height: 24),

                // ── FOOTER ──
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colorScheme.outlineVariant.withOpacity(0.3),
                    ),
                  ),
                  child: Row(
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

  // ─── NOTIFICATION CARD (Switch) ───
  Widget _buildNotificationCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final cardColor = colorScheme.surfaceContainerHighest;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: colorScheme.onSurface,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: _isSaving ? null : onChanged,
            activeColor: colorScheme.primary,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ],
      ),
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
