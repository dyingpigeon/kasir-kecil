// lib/screens/setting/security_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kasir_kecil/services/local/pin_service.dart';
import 'package:kasir_kecil/controllers/security_controller.dart';
import 'package:kasir_kecil/utils/auth_helper.dart'; // ✅ tambahkan import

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
    _controller = SecurityController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.loadData();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Fungsi sementara untuk memunculkan dialog input PIN
  // Nanti Anda bisa menggantinya dengan halaman Numpad khusus agar lebih cantik
  Future<String?> _tampilkanDialogInputPin({
    required String title,
    required String subtitle,
  }) {
    String pin = '';
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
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
              onPressed: () => Navigator.pop(context, null), // Batal
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, pin), // Lanjut
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF2C2C2E) : Colors.white;

    return Scaffold(
      appBar: AppBar(title: const Text('Keamanan'), centerTitle: false),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, child) {
          if (_controller.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          return ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              // 1. APP LOCK TOGGLE
              _buildCard(
                cardColor: cardColor,
                child: SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  value: _controller.appLockEnabled,
                  onChanged: _onAppLockToggle, // ✅ fungsi baru
                  activeColor: Colors.tealAccent.shade400,
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.fingerprint,
                      color: Colors.orange.shade900,
                    ),
                  ),
                  title: const Text(
                    'App Lock',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'Opsional — biometrik/PIN',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // 2. DURASI TIMEOUT
              _buildSectionTitle('DURASI TIMEOUT'),
              _buildCard(
                cardColor: cardColor,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('App terkunci otomatis setelah tidak digunakan'),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8.0,
                      runSpacing: 8.0,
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

              // 3. LOG AKTIVITAS
              _buildSectionTitle('LOG AKTIVITAS'),
              if (_controller.logs.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text('Belum ada log aktivitas.'),
                )
              else
                _buildCard(
                  cardColor: cardColor,
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _controller.logs.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1, indent: 16, endIndent: 16),
                    itemBuilder: (context, index) {
                      return _buildLogTile(_controller.logs[index]);
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  // ============================================================
  // ✅ FUNGSI BARU: handle toggle dengan autentikasi
  // ============================================================
  // Future<void> _onAppLockToggle(bool newValue) async {
  //   // 1. Minta autentikasi
  //   final authenticated = await AuthHelper.authenticateUser(
  //     reason: 'Verifikasi untuk mengubah pengaturan keamanan.',
  //   );

  //   // 2. Jika gagal, tampilkan pesan dan tidak lanjutkan
  //   if (!authenticated) {
  //     if (mounted) {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         const SnackBar(
  //           content: Text('Autentikasi gagal. Pengaturan tidak diubah.'),
  //           backgroundColor: Colors.red,
  //         ),
  //       );
  //     }
  //     return;
  //   }

  //   // 3. Jika berhasil, lanjutkan toggle di controller
  //   _controller.toggleAppLock(newValue);
  // }

  // Pastikan Anda sudah mengimpor kedua file ini di bagian atas:
  // import 'package:kasir_kecil/utils/auth_helper.dart';
  // import 'package:kasir_kecil/services/pin_service.dart';

  Future<void> _onAppLockToggle(bool newValue) async {
    final pinService = PinService();
    final hasCustomPin = await pinService.hasPin();

    if (newValue == true) {
      // ── SKENARIO: OFF → ON ──────────────────────────────────────
      final authResult = await AuthHelper.authenticateWithResult(
        reason: 'Verifikasi untuk mengaktifkan keamanan aplikasi.',
      );

      if (authResult == AuthResult.success) {
        // HP punya biometrik dan berhasil
        _controller.toggleAppLock(true);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('App Lock aktif menggunakan keamanan HP.'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        // Baik noBiometrics MAUPUN gagal/batal → tawarkan PIN Mandiri
        // (user batal pun tetap diberi kesempatan pakai PIN)
        if (!mounted) return;
        final pinBaru = await _tampilkanDialogInputPin(
          title: 'Buat PIN Mandiri',
          subtitle: authResult == AuthResult.noBiometrics
              ? 'HP tidak memiliki kunci layar aktif. Buat 6 digit PIN:'
              : 'Autentikasi dibatalkan. Gunakan PIN 6 digit sebagai gantinya:',
        );

        if (pinBaru != null && pinBaru.length == 6) {
          if (!mounted) return;
          final konfirmasiPin = await _tampilkanDialogInputPin(
            title: 'Konfirmasi PIN',
            subtitle: 'Masukkan ulang 6 digit PIN Anda:',
          );

          if (pinBaru == konfirmasiPin) {
            await pinService.setPin(pinBaru);
            _controller.toggleAppLock(true);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('PIN berhasil dibuat. App Lock Aktif.'),
                  backgroundColor: Colors.green,
                ),
              );
            }
          } else {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('PIN tidak cocok. Batal mengaktifkan.'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
        }
        // Jika user tutup dialog tanpa isi PIN → toggle tidak jadi ON, tidak ada pesan error
      }
    } else {
      // ── SKENARIO: ON → OFF ──────────────────────────────────────
      if (hasCustomPin) {
        // Pakai PIN Mandiri untuk verifikasi
        if (!mounted) return;
        final inputPin = await _tampilkanDialogInputPin(
          title: 'Matikan App Lock',
          subtitle: 'Masukkan 6 digit PIN aplikasi Anda:',
        );

        if (inputPin != null) {
          final isValid = await pinService.verifyPin(inputPin);
          if (isValid) {
            await pinService.deletePin();
            _controller.toggleAppLock(false);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('App Lock dinonaktifkan.'),
                  backgroundColor: Colors.green,
                ),
              );
            }
          } else {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('PIN salah. Pengaturan tidak diubah.'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
        }
      } else {
        // Pakai biometrik HP untuk verifikasi
        final authResult = await AuthHelper.authenticateWithResult(
          reason: 'Verifikasi untuk mematikan keamanan aplikasi.',
        );

        if (authResult == AuthResult.success) {
          _controller.toggleAppLock(false);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('App Lock dinonaktifkan.'),
                backgroundColor: Colors.green,
              ),
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Autentikasi gagal. Batal mematikan App Lock.'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      }
    }
  }

  // --- WIDGET HELPERS (PURE UI) ---

  Widget _buildSectionTitle(String title) {
    return Padding(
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
  }

  Widget _buildCard({
    required Color cardColor,
    required Widget child,
    EdgeInsetsGeometry? padding,
  }) {
    return Material(
      color: cardColor,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.withOpacity(0.2)),
      ),
      child: padding != null ? Padding(padding: padding, child: child) : child,
    );
  }

  Widget _buildTimeoutChip(int minutes, String label) {
    final isSelected = _controller.selectedTimeout == minutes;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: _controller.appLockEnabled
          ? (bool selected) {
              if (selected) _controller.updateTimeout(minutes);
            }
          : null,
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
    final eventType = log['event_type'] as String? ?? 'unknown';
    final method = log['method'] as String? ?? '';
    final createdAt = log['created_at'] as String? ?? '';

    String title = '';
    Color badgeColor = Colors.grey;
    String badgeText = '';
    Color badgeTextColor = Colors.white;

    if (eventType == 'unlock_success') {
      title = 'Berhasil — biometrik/PIN';
      badgeText = 'OK';
      badgeColor = Colors.green.shade100;
      badgeTextColor = Colors.green.shade800;
    } else if (eventType == 'unlock_failed') {
      title = 'Gagal — PIN salah';
      badgeText = 'Gagal';
      badgeColor = Colors.red.shade100;
      badgeTextColor = Colors.red.shade800;
    } else if (eventType == 'timeout_locked' || eventType == 'app_locked') {
      title =
          'Terkunci — ${eventType == 'timeout_locked' ? 'timeout' : 'sistem'}';
      badgeText = 'Timeout';
      badgeColor = Colors.red.shade50;
      badgeTextColor = Colors.red.shade400;
    }

    String formattedDate = createdAt;
    try {
      if (createdAt.isNotEmpty) {
        final dt = DateTime.parse(createdAt);
        final months = [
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
