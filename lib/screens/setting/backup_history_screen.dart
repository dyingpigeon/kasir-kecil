// lib/screens/setting/backup_history_screen.dart

import 'package:flutter/material.dart';
import 'package:kasir_kecil/database/database_helper.dart';

class BackupHistoryScreen extends StatefulWidget {
  const BackupHistoryScreen({super.key});

  @override
  State<BackupHistoryScreen> createState() => _BackupHistoryScreenState();
}

class _BackupHistoryScreenState extends State<BackupHistoryScreen> {
  final _dbHelper = DatabaseHelperNew.instance;
  List<Map<String, dynamic>> _logs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    final logs = await _dbHelper.backup.getRecentLogs();
    if (!mounted) return;
    setState(() {
      _logs = logs;
      _isLoading = false;
    });
  }

  String _formatDate(String? raw) {
    if (raw == null || raw.isEmpty) return '-';
    try {
      final dt = DateTime.parse(raw);
      const months = [
        '',
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'Mei',
        'Jun',
        'Jul',
        'Ags',
        'Sep',
        'Okt',
        'Nov',
        'Des',
      ];
      return '${dt.day} ${months[dt.month]} · ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return raw;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Backup'), centerTitle: false),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _logs.isEmpty
          ? const Center(child: Text('Belum ada riwayat backup.'))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _logs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, index) {
                final log = _logs[index];
                final status = log['status'] as String? ?? '';
                final type = log['type'] as String? ?? '';
                final trigger = log['trigger'] as String? ?? '';
                final errorMsg = log['error_msg'] as String?;

                final isSuccess = status == 'success';
                final isPartial = status == 'partial';

                final title = trigger == 'auto'
                    ? 'Backup otomatis'
                    : 'Backup manual';
                final subtitle =
                    '${type == 'google_drive' ? 'Google Drive' : 'Lokal'} · ${_formatDate(log['created_at'] as String?)}';

                Color badgeColor;
                Color badgeTextColor;
                String badgeText;

                if (isSuccess) {
                  badgeColor = Colors.green.shade100;
                  badgeTextColor = Colors.green.shade800;
                  badgeText = 'Berhasil';
                } else if (isPartial) {
                  badgeColor = Colors.orange.shade100;
                  badgeTextColor = Colors.orange.shade800;
                  badgeText = 'Sebagian';
                } else {
                  badgeColor = Colors.red.shade100;
                  badgeTextColor = Colors.red.shade800;
                  badgeText = 'Gagal';
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    subtitle,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: badgeColor,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                badgeText,
                                style: TextStyle(
                                  color: badgeTextColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Tampilkan pesan error jika ada
                    if (errorMsg != null && errorMsg.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(top: 4),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          errorMsg,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.orange.shade900,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
    );
  }
}
