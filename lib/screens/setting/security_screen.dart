// lib/screens/setting/security_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:kasir_kecil/services/local/pin_service.dart';
import 'package:kasir_kecil/controllers/security_controller.dart';
import 'package:kasir_kecil/utils/auth_helper.dart';

class SecurityScreen extends StatefulWidget {
  const SecurityScreen({super.key});

  @override
  State<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends State<SecurityScreen> {
  late final SecurityController _controller;

  @override
  void initState() {
    super.initState();
    _controller = context.read<SecurityController>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.loadData();
    });
  }

  @override
  void dispose() {
    // _controller.dispose();
    super.dispose();
  }

  // ── Dialog input PIN ──────────────────────────────────────────

  Future<String?> _dialogInputPin({
    required String title,
    required String subtitle,
  }) {
    String pin = '';
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(title, style: const TextStyle(fontSize: 18)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(subtitle, style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 16),
            TextField(
              autofocus: true,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, letterSpacing: 8),
              onChanged: (value) => pin = value,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, null),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, pin),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? Colors.red : Colors.green,
      ),
    );
  }

  // ── Toggle App Lock ───────────────────────────────────────────

  Future<void> _onAppLockToggle(bool newValue) async {
    final pinService = PinService();

    if (newValue) {
      // OFF → ON: wajib buat PIN dulu
      final pin1 = await _dialogInputPin(
        title: 'Buat PIN Aplikasi',
        subtitle: 'Masukkan 6 digit PIN untuk mengunci aplikasi:',
      );
      if (pin1 == null || pin1.length != 6) return;

      final pin2 = await _dialogInputPin(
        title: 'Konfirmasi PIN',
        subtitle: 'Masukkan ulang PIN yang sama:',
      );
      if (pin2 == null) return;

      if (pin1 != pin2) {
        _snack('PIN tidak cocok. Coba lagi.', error: true);
        return;
      }

      await pinService.setPin(pin1);
      await _controller.toggleAppLock(true);
      _snack('App Lock aktif. PIN berhasil dibuat.');
    } else {
      // ON → OFF: verifikasi PIN dulu
      final inputPin = await _dialogInputPin(
        title: 'Matikan App Lock',
        subtitle: 'Masukkan PIN aplikasi untuk konfirmasi:',
      );
      if (inputPin == null) return;

      final isValid = await pinService.verifyPin(inputPin);
      if (!isValid) {
        _snack('PIN salah. Pengaturan tidak diubah.', error: true);
        return;
      }

      await pinService.deletePin();
      await _controller.toggleAppLock(false); // ini juga matikan biometrik
      _snack('App Lock dinonaktifkan.');
    }
  }

  // ── Toggle Biometrik ──────────────────────────────────────────

  Future<void> _onBiometricToggle(bool newValue) async {
    if (newValue) {
      // Test biometrik dulu sebelum aktifkan
      final hasBio = await AuthHelper.canCheckBiometrics();
      if (!hasBio) {
        _snack('HP tidak memiliki biometrik aktif.', error: true);
        return;
      }

      final result = await AuthHelper.authenticateWithResult(
        reason: 'Konfirmasi biometrik untuk mengaktifkan fitur ini.',
      );

      if (result == AuthResult.success) {
        await _controller.toggleBiometric(true);
        _snack('Biometrik aktif. Bisa digunakan untuk membuka aplikasi.');
      } else {
        _snack('Verifikasi biometrik gagal.', error: true);
      }
    } else {
      // Langsung matikan, tidak perlu verifikasi (PIN masih aktif sebagai backup)
      await _controller.toggleBiometric(false);
      _snack('Biometrik dinonaktifkan.');
    }
  }

  // ── Build ─────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF2C2C2E) : Colors.white;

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
          "Keamanan Aplikasi",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        centerTitle: true,
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          if (_controller.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ── 1. APP LOCK ──────────────────────────────────
              _buildSectionTitle('KUNCI APLIKASI'),
              _buildCard(
                cardColor: cardColor,
                child: SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  value: _controller.appLockEnabled,
                  onChanged: _onAppLockToggle,
                  activeColor: Colors.tealAccent.shade400,
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.lock, color: Colors.orange.shade900),
                  ),
                  title: const Text(
                    'App Lock',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    _controller.appLockEnabled
                        ? 'Aktif — PIN diperlukan untuk membuka'
                        : 'Nonaktif',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),

              // ── 2. BIOMETRIK (hanya muncul jika App Lock aktif) ──
              if (_controller.appLockEnabled) ...[
                const SizedBox(height: 12),
                _buildCard(
                  cardColor: cardColor,
                  child: SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    value: _controller.biometricEnabled,
                    onChanged: _onBiometricToggle,
                    activeColor: Colors.tealAccent.shade400,
                    secondary: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.fingerprint,
                        color: Colors.blue.shade700,
                      ),
                    ),
                    title: const Text(
                      'Sidik Jari / Wajah',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: const Text(
                      'Opsional — buka aplikasi tanpa ketik PIN',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // ── 3. TIMEOUT (hanya jika App Lock aktif) ───────
              if (_controller.appLockEnabled) ...[
                _buildSectionTitle('DURASI TIMEOUT'),
                _buildCard(
                  cardColor: cardColor,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'App terkunci otomatis setelah tidak digunakan',
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildTimeoutChip(1, '1 menit'),
                          _buildTimeoutChip(5, '5 menit'),
                          _buildTimeoutChip(15, '15 menit'),
                          _buildTimeoutChip(30, '30 menit'),
                          _buildTimeoutChip(0, 'Tidak pernah'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],

              // ── 4. LOG AKTIVITAS ──────────────────────────────
              _buildSectionTitle('LOG AKTIVITAS'),
              if (_controller.logs.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Belum ada log aktivitas.'),
                )
              else
                _buildCard(
                  cardColor: cardColor,
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _controller.logs.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, indent: 16, endIndent: 16),
                    itemBuilder: (_, index) =>
                        _buildLogTile(_controller.logs[index]),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  // ── Widget helpers ────────────────────────────────────────────

  Widget _buildSectionTitle(String title) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 8),
    child: Text(
      title,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.2,
        color: Colors.grey,
      ),
    ),
  );

  Widget _buildCard({
    required Color cardColor,
    required Widget child,
    EdgeInsetsGeometry? padding,
  }) => Material(
    color: cardColor,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: Colors.grey.withOpacity(0.2)),
    ),
    child: padding != null ? Padding(padding: padding, child: child) : child,
  );

  Widget _buildTimeoutChip(int minutes, String label) {
    final isSelected = _controller.selectedTimeout == minutes;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) _controller.updateTimeout(minutes);
      },
      selectedColor: const Color(0xFF1F2937),
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.grey.shade400,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      backgroundColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? Colors.transparent : Colors.grey.shade600,
        ),
      ),
    );
  }

  Widget _buildLogTile(Map<String, dynamic> log) {
    final eventType = log['event_type'] as String? ?? '';
    final createdAt = log['created_at'] as String? ?? '';

    String title;
    Color badgeColor;
    String badgeText;
    Color badgeTextColor;

    switch (eventType) {
      case 'unlock_success':
        title = 'Berhasil dibuka';
        badgeText = 'OK';
        badgeColor = Colors.green.shade100;
        badgeTextColor = Colors.green.shade800;
        break;
      case 'unlock_failed':
        title = 'Gagal — PIN salah';
        badgeText = 'Gagal';
        badgeColor = Colors.red.shade100;
        badgeTextColor = Colors.red.shade800;
        break;
      case 'timeout_locked':
        title = 'Terkunci — timeout';
        badgeText = 'Timeout';
        badgeColor = Colors.orange.shade100;
        badgeTextColor = Colors.orange.shade800;
        break;
      case 'app_locked':
        title = 'Terkunci — sistem';
        badgeText = 'Kunci';
        badgeColor = Colors.red.shade50;
        badgeTextColor = Colors.red.shade400;
        break;
      default:
        title = eventType;
        badgeText = '-';
        badgeColor = Colors.grey.shade100;
        badgeTextColor = Colors.grey.shade800;
    }

    String formattedDate = createdAt;
    try {
      if (createdAt.isNotEmpty) {
        final dt = DateTime.parse(createdAt);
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
        formattedDate =
            '${dt.day} ${months[dt.month]} · ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      }
    } catch (_) {}

    return ListTile(
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
      subtitle: Text(
        formattedDate,
        style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
      ),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
    );
  }
}
