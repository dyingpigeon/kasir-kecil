// lib/screens/session/tutup_hari_sheet.dart

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:kasir_kecil/controllers/session_controller.dart';
import 'package:flutter/services.dart';

/// BottomSheet stepper 4 langkah untuk tutup hari.
/// Dipanggil dari LaporanScreen via showModalBottomSheet.
Future<bool> showTutupHariSheet(BuildContext context) async {
  final session = context.read<SessionController>();
  await session.mulaiTutupHari();

  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    builder: (_) => const _TutupHariSheet(),
  );

  return result ?? false;
}

class _TutupHariSheet extends StatefulWidget {
  const _TutupHariSheet();

  @override
  State<_TutupHariSheet> createState() => _TutupHariSheetState();
}

class _TutupHariSheetState extends State<_TutupHariSheet> {
  final _kasController = TextEditingController();
  final _selisihController = TextEditingController();
  final _catatanController = TextEditingController();

  @override
  void dispose() {
    _kasController.dispose();
    _selisihController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  String _fmt(num angka) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(angka);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final session = context.watch<SessionController>();

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Handle bar ─────────────────────────────────────────
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 16),

          // ── Header ─────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Icon(Icons.lock_clock_outlined, color: colorScheme.primary),
                const SizedBox(width: 10),
                Text(
                  'Tutup Hari',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                const Spacer(),
                // Indikator step
                Text(
                  'Langkah ${session.stepTutup + 1} / 4',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),

          // ── Step indicator bar ──────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: List.generate(4, (i) {
                final aktif = i == session.stepTutup;
                final selesai = i < session.stepTutup;
                return Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    height: 4,
                    decoration: BoxDecoration(
                      color: selesai
                          ? Colors.green
                          : aktif
                          ? colorScheme.primary
                          : colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                );
              }),
            ),
          ),

          const Divider(height: 1),

          // ── Konten per step ─────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: _buildStep(context, session, colorScheme),
            ),
          ),

          // ── Navigasi bawah ──────────────────────────────────────
          const Divider(height: 1),
          Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              MediaQuery.of(context).viewInsets.bottom + 16,
            ),
            child: _buildNavigasi(context, session, colorScheme),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // STEP CONTENT
  // ═══════════════════════════════════════════════════════════════

  Widget _buildStep(
    BuildContext context,
    SessionController session,
    ColorScheme colorScheme,
  ) {
    switch (session.stepTutup) {
      case 0:
        return _buildStep1CekKas(session, colorScheme);
      case 1:
        return _buildStep2Ringkasan(session, colorScheme);
      case 2:
        return _buildStep3Catatan(colorScheme);
      case 3:
        return _buildStep4Konfirmasi(session, colorScheme);
      default:
        return const SizedBox.shrink();
    }
  }

  // ── Step 1: Cek Kas Fisik ──────────────────────────────────────
  Widget _buildStep1CekKas(SessionController session, ColorScheme colorScheme) {
    final ekspektasi = session.ekspektasiKas ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StepTitle(
          icon: Icons.account_balance_wallet_outlined,
          title: 'Cek Kas Fisik',
          subtitle: 'Hitung uang tunai di laci kasir dan masukkan nominalnya.',
          colorScheme: colorScheme,
        ),
        const SizedBox(height: 20),

        // Ekspektasi kas dari sistem
        _InfoRow(
          label: 'Modal awal kas',
          value: _fmt(session.modalAwalKas),
          colorScheme: colorScheme,
        ),
        const SizedBox(height: 8),
        _InfoRow(
          label: 'Ekspektasi kas (sistem)',
          value: _fmt(ekspektasi),
          colorScheme: colorScheme,
          highlight: true,
        ),
        const SizedBox(height: 20),

        // Input kas fisik
        Text(
          'Uang fisik di laci kasir',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _kasController,
          keyboardType: TextInputType.number,
          autofocus: true,
          // 💡 TAMBAHKAN INPUT FORMATTER DI SINI
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            CurrencyInputFormatter(),
          ],
          decoration: InputDecoration(
            prefixText: 'Rp ',
            hintText: '0',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            filled: true,
            fillColor: colorScheme.surfaceContainerHighest,
          ),
          onChanged: (val) {
            // 💡 TETAP AMAN: Bersihkan titik/karakter non-angka untuk dikirim sebagai int mentah
            final nominal =
                int.tryParse(val.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
            session.setKasFisikInput(nominal);
          },
        ),

        // Tampilkan selisih kalau sudah ada input
        if (session.kasFisikInput != null) ...[
          const SizedBox(height: 16),
          _SelisihCard(selisih: session.selisihKas, colorScheme: colorScheme),
        ],

        // Input catatan selisih — wajib kalau ada selisih
        if (session.adaSelisih) ...[
          const SizedBox(height: 16),
          Text(
            'Catatan penyebab selisih (wajib)',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colorScheme.error,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _selisihController,
            maxLines: 2,
            decoration: InputDecoration(
              hintText: 'Contoh: kembalian salah, uang tertinggal di saku...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: colorScheme.errorContainer.withValues(alpha: 0.3),
            ),
            onChanged: session.setCatatanSelisih,
          ),
        ],
      ],
    );
  }

  // ── Step 2: Ringkasan (read-only) ─────────────────────────────
  Widget _buildStep2Ringkasan(
    SessionController session,
    ColorScheme colorScheme,
  ) {
    final snap = session.snapshotSesi;
    if (snap == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final omzet = (snap['omzet'] as num?)?.toInt() ?? 0;
    final labaKotor = (snap['laba_kotor'] as num?)?.toInt() ?? 0;
    final labaBersih = (snap['laba_bersih'] as num?)?.toInt() ?? 0;
    final totalTrx = (snap['total_trx'] as num?)?.toInt() ?? 0;
    final totalVoid = (snap['total_void'] as num?)?.toInt() ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StepTitle(
          icon: Icons.summarize_outlined,
          title: 'Ringkasan Hari Ini',
          subtitle: 'Pastikan data berikut sudah sesuai sebelum menutup hari.',
          colorScheme: colorScheme,
        ),
        const SizedBox(height: 20),

        _RingkasanCard(
          colorScheme: colorScheme,
          children: [
            _InfoRow(
              label: 'Omzet',
              value: _fmt(omzet),
              colorScheme: colorScheme,
              highlight: true,
            ),
            _InfoRow(
              label: 'Laba kotor',
              value: _fmt(labaKotor),
              colorScheme: colorScheme,
            ),
            _InfoRow(
              label: 'Laba bersih',
              value: _fmt(labaBersih),
              colorScheme: colorScheme,
              highlight: true,
            ),
          ],
        ),
        const SizedBox(height: 12),

        _RingkasanCard(
          colorScheme: colorScheme,
          children: [
            _InfoRow(
              label: 'Total transaksi',
              value: '$totalTrx transaksi',
              colorScheme: colorScheme,
            ),
            _InfoRow(
              label: 'Transaksi void',
              value: '$totalVoid transaksi',
              colorScheme: colorScheme,
              valueColor: totalVoid > 0 ? colorScheme.error : null,
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Hasil cek kas dari step 1
        _RingkasanCard(
          colorScheme: colorScheme,
          children: [
            _InfoRow(
              label: 'Kas fisik',
              value: _fmt(session.kasFisikInput ?? 0),
              colorScheme: colorScheme,
            ),
            _InfoRow(
              label: 'Selisih kas',
              value:
                  _fmt(session.selisihKas.abs()) +
                  (session.selisihKas > 0
                      ? ' (lebih)'
                      : session.selisihKas < 0
                      ? ' (kurang)'
                      : ' (pas ✓)'),
              colorScheme: colorScheme,
              valueColor: session.adaSelisih ? colorScheme.error : Colors.green,
            ),
          ],
        ),
      ],
    );
  }

  // ── Step 3: Catatan hari (opsional) ───────────────────────────
  Widget _buildStep3Catatan(ColorScheme colorScheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StepTitle(
          icon: Icons.edit_note_outlined,
          title: 'Catatan Hari Ini',
          subtitle: 'Opsional — catat kejadian penting hari ini.',
          colorScheme: colorScheme,
        ),
        const SizedBox(height: 20),

        TextField(
          controller: _catatanController,
          maxLines: 5,
          decoration: InputDecoration(
            hintText:
                'Contoh: mesin printer error jam 14.00, ada komplain pelanggan, stok kertas hampir habis...',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            filled: true,
            fillColor: colorScheme.surfaceContainerHighest,
          ),
          onChanged: context.read<SessionController>().setCatatanHari,
        ),
        const SizedBox(height: 12),
        Text(
          'Bisa dikosongkan jika tidak ada catatan.',
          style: TextStyle(
            fontSize: 12,
            color: colorScheme.onSurfaceVariant,
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    );
  }

  // ── Step 4: Konfirmasi & Kunci ────────────────────────────────
  Widget _buildStep4Konfirmasi(
    SessionController session,
    ColorScheme colorScheme,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StepTitle(
          icon: Icons.lock_outline,
          title: 'Konfirmasi & Kunci',
          subtitle:
              'Setelah ditutup, data hari ini akan dikunci. Transaksi baru bisa dilakukan setelah buka hari baru.',
          colorScheme: colorScheme,
        ),
        const SizedBox(height: 20),

        // Warning card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colorScheme.errorContainer.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colorScheme.error.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: colorScheme.error),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Tindakan ini tidak dapat dibatalkan. Pastikan semua transaksi hari ini sudah benar.',
                  style: TextStyle(
                    fontSize: 13,
                    color: colorScheme.onErrorContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Ringkasan singkat
        _RingkasanCard(
          colorScheme: colorScheme,
          children: [
            _InfoRow(
              label: 'Kas fisik akhir',
              value: _fmt(session.kasFisikInput ?? 0),
              colorScheme: colorScheme,
            ),
            _InfoRow(
              label: 'Selisih kas',
              value: session.adaSelisih
                  ? _fmt(session.selisihKas.abs()) +
                        (session.selisihKas > 0 ? ' (lebih)' : ' (kurang)')
                  : 'Pas ✓',
              colorScheme: colorScheme,
              valueColor: session.adaSelisih ? colorScheme.error : Colors.green,
            ),
            if (_catatanController.text.isNotEmpty)
              _InfoRow(
                label: 'Catatan',
                value: _catatanController.text,
                colorScheme: colorScheme,
              ),
          ],
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // NAVIGASI BAWAH
  // ═══════════════════════════════════════════════════════════════

  Widget _buildNavigasi(
    BuildContext context,
    SessionController session,
    ColorScheme colorScheme,
  ) {
    final isStep1 = session.stepTutup == 0;
    final isStep4 = session.stepTutup == 3;

    return Row(
      children: [
        // Tombol kiri — Batal (step 1) atau Kembali
        if (isStep1)
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          )
        else
          OutlinedButton.icon(
            onPressed: session.isLoading ? null : session.prevStep,
            icon: const Icon(Icons.arrow_back, size: 16),
            label: const Text('Kembali'),
          ),

        const SizedBox(width: 12),

        // Tombol kanan — Lanjut atau Tutup Hari
        Expanded(
          child: isStep4
              ? FilledButton.icon(
                  onPressed: session.isLoading
                      ? null
                      : () async {
                          final berhasil = await session.eksekusiTutupHari();
                          if (context.mounted) {
                            Navigator.of(context).pop(berhasil);
                          }
                        },
                  icon: session.isLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.lock),
                  label: Text(
                    session.isLoading
                        ? 'Menutup hari...'
                        : 'Tutup & Kunci Hari Ini',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: colorScheme.error,
                    foregroundColor: colorScheme.onError,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                )
              : FilledButton.icon(
                  onPressed: _canNext(session) ? session.nextStep : null,
                  icon: const Icon(Icons.arrow_forward, size: 16),
                  label: Text(session.stepTutup == 2 ? 'Lanjut' : 'Lanjut'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
        ),
      ],
    );
  }

  /// Validasi apakah bisa lanjut ke step berikutnya
  bool _canNext(SessionController session) {
    switch (session.stepTutup) {
      case 0:
        return session.isStep1Valid();
      case 1:
      case 2:
        return true; // Step 2 read-only, step 3 opsional
      default:
        return false;
    }
  }
}

// ═══════════════════════════════════════════════════════════════
// HELPER WIDGETS
// ═══════════════════════════════════════════════════════════════

class _StepTitle extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final ColorScheme colorScheme;

  const _StepTitle({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: colorScheme.onPrimaryContainer, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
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
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final ColorScheme colorScheme;
  final bool highlight;
  final Color? valueColor;

  const _InfoRow({
    required this.label,
    required this.value,
    required this.colorScheme,
    this.highlight = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: highlight ? FontWeight.bold : FontWeight.w500,
              color:
                  valueColor ??
                  (highlight ? colorScheme.primary : colorScheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

class _RingkasanCard extends StatelessWidget {
  final ColorScheme colorScheme;
  final List<Widget> children;

  const _RingkasanCard({required this.colorScheme, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(children: children),
    );
  }
}

class _SelisihCard extends StatelessWidget {
  final int selisih;
  final ColorScheme colorScheme;

  const _SelisihCard({required this.selisih, required this.colorScheme});

  String _fmt(num angka) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(angka);
  }

  @override
  Widget build(BuildContext context) {
    final pas = selisih == 0;
    final lebih = selisih > 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: pas
            ? Colors.green.withValues(alpha: 0.1)
            : colorScheme.errorContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: pas ? Colors.green : colorScheme.error.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          Icon(
            pas ? Icons.check_circle_outline : Icons.warning_amber_rounded,
            color: pas ? Colors.green : colorScheme.error,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              pas
                  ? 'Kas pas — tidak ada selisih ✓'
                  : lebih
                  ? 'Kas lebih ${_fmt(selisih.abs())} dari ekspektasi'
                  : 'Kas kurang ${_fmt(selisih.abs())} dari ekspektasi',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: pas ? Colors.green.shade700 : colorScheme.error,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CurrencyInputFormatter extends TextInputFormatter {
  final NumberFormat _formatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: '',
    decimalDigits: 0,
  );

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) {
      return newValue.copyWith(text: '');
    }

    // Bersihkan karakter non-angka
    final cleanStr = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    final number = int.tryParse(cleanStr) ?? 0;

    if (number == 0) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    // Format angka ke ribuan (misal: 10.000)
    final newText = _formatter.format(number).trim();

    return TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: newText.length),
    );
  }
}
