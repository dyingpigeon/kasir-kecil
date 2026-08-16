// lib/screens/session/buka_hari_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kasir_kecil/controllers/session_controller.dart';

/// Overlay prompt yang muncul ketika belum ada sesi aktif.
/// Ditampilkan sebagai full-screen di atas MainNavigation.
class BukaHariScreen extends StatefulWidget {
  const BukaHariScreen({super.key});

  @override
  State<BukaHariScreen> createState() => _BukaHariScreenState();
}

class _BukaHariScreenState extends State<BukaHariScreen> {
  final _modalController = TextEditingController();
  bool _showManualInput = false;

  @override
  void dispose() {
    _modalController.dispose();
    super.dispose();
  }

  String _fmt(double angka) {
    if (angka >= 1000000)
      return 'Rp ${(angka / 1000000).toStringAsFixed(1)} jt';
    if (angka >= 1000) return 'Rp ${(angka / 1000).toStringAsFixed(0)} rb';
    return 'Rp ${angka.toStringAsFixed(0)}';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final session = context.watch<SessionController>();
    final now = DateTime.now();
    final jamStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final hariStr = [
      'Minggu',
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
    ][now.weekday % 7];
    final tglStr =
        '$hariStr, ${now.day} ${['', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Ags', 'Sep', 'Okt', 'Nov', 'Des'][now.month]} ${now.year}';

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const Spacer(flex: 2),

              // ── Ikon & waktu ──────────────────────────────────────
              Icon(
                Icons.storefront_outlined,
                size: 64,
                color: colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                jamStr,
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                tglStr,
                style: TextStyle(
                  fontSize: 14,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),

              const Spacer(flex: 1),

              // ── Judul ─────────────────────────────────────────────
              Text(
                'Toko belum dibuka',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Pilih mode untuk melanjutkan.',
                style: TextStyle(
                  fontSize: 14,
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),

              const Spacer(flex: 1),

              // ── Input modal manual (kalau setting = manual) ────────
              if (_showManualInput) ...[
                _ModalInputCard(
                  controller: _modalController,
                  colorScheme: colorScheme,
                ),
                const SizedBox(height: 16),
              ],

              // ── Tombol Buka Toko ──────────────────────────────────
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: session.isLoading
                      ? null
                      : () async {
                          if (_showManualInput) {
                            final nominal =
                                int.tryParse(
                                  _modalController.text.replaceAll(
                                    RegExp(r'[^0-9]'),
                                    '',
                                  ),
                                ) ??
                                0;
                            await session.bukaTokoManual(nominal);
                          } else {
                            await session.bukaToko();
                          }
                        },
                  icon: session.isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.play_arrow_rounded),
                  label: Text(
                    session.isLoading
                        ? 'Membuka toko...'
                        : 'Buka Toko Sekarang',
                  ),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // ── Tombol Read Only ──────────────────────────────────
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: session.isLoading
                      ? null
                      : () => session.masukReadOnly(),
                  icon: const Icon(Icons.visibility_outlined),
                  label: const Text('Lihat Laporan / Data Saja'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),

              const Spacer(flex: 2),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Widget input modal manual ──────────────────────────────────────────────────

class _ModalInputCard extends StatelessWidget {
  final TextEditingController controller;
  final ColorScheme colorScheme;

  const _ModalInputCard({required this.controller, required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Modal awal kas',
            style: TextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: InputDecoration(
              prefixText: 'Rp ',
              hintText: '0',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: colorScheme.surface,
            ),
          ),
        ],
      ),
    );
  }
}
