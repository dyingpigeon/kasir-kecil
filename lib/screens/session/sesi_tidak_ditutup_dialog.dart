// lib/screens/session/sesi_tidak_ditutup_dialog.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kasir_kecil/controllers/session_controller.dart';

/// Dialog yang muncul ketika aplikasi mendeteksi sesi kemarin tidak ditutup.
/// User diberi 2 pilihan: lanjutkan sesi lama atau buka hari baru.
Future<void> showSesiTidakDitutupDialog(BuildContext context) async {
  await showDialog(
    context: context,
    barrierDismissible: false, // wajib pilih salah satu
    builder: (_) => const _SesiTidakDitutupDialog(),
  );
}

class _SesiTidakDitutupDialog extends StatelessWidget {
  const _SesiTidakDitutupDialog();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final session = context.watch<SessionController>();
    final sesiLama = session.sesiTidakDitutup;

    // Format waktu sesi lama
    String waktuLama = '-';
    if (sesiLama != null) {
      final opened = DateTime.tryParse(sesiLama['opened_at'] ?? '');
      if (opened != null) {
        waktuLama =
            '${opened.day}/${opened.month} pukul ${opened.hour.toString().padLeft(2, '0')}:${opened.minute.toString().padLeft(2, '0')}';
      }
    }

    return AlertDialog(
      icon: Icon(
        Icons.warning_amber_rounded,
        size: 40,
        color: colorScheme.error,
      ),
      title: const Text('Sesi Belum Ditutup', textAlign: TextAlign.center),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Ditemukan sesi yang dibuka pada $waktuLama dan belum ditutup.',
            textAlign: TextAlign.center,
            style: TextStyle(color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          Text(
            'Apa yang ingin kamu lakukan?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      actions: [
        // ── Opsi 1: Lanjutkan sesi lama ──────────────────────────
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: session.isLoading
                ? null
                : () async {
                    await session.lanjutkanSesiLama();
                    if (context.mounted) Navigator.of(context).pop();
                  },
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Lanjutkan — masih berjualan'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // ── Opsi 2: Buka hari baru ────────────────────────────────
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: session.isLoading
                ? null
                : () async {
                    await session.bukaToko();
                    if (context.mounted) Navigator.of(context).pop();
                  },
            icon: const Icon(Icons.skip_next_rounded),
            label: const Text('Lupa tutup — buka hari baru'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),

        if (session.isLoading) ...[
          const SizedBox(height: 12),
          const Center(child: CircularProgressIndicator()),
        ],
      ],
    );
  }
}
