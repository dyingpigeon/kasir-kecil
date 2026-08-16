import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../widgets/hero_omzet_card.dart';
import '../widgets/quick_stats_row.dart';
import '../widgets/financial_details_card.dart';
import '../widgets/top_produk_card.dart';
import '../widgets/laporan_action_buttons.dart';
import '../widgets/transaction_card.dart';
import '../widgets/peak_hours_card.dart';
import '../riwayat_transaksi_screen.dart';

/// Dashboard laporan per shift/sesi.
///
/// Arsitektur seragam dengan DailyDashboardView: semua data diterima
/// sebagai parameter dari parent (LaporanScreen), tidak ada context.watch
/// langsung ke controller di dalam view ini.
///
/// Hierarki informasi (atas → bawah):
///   1. _SesiNavigator   — dropdown + panah prev/next sesi
///   2. _StatusBadge     — status sesi (open / closed)
///   3. HeroOmzetCard    — omzet shift
///   4. QuickStatsRow    — transaksi · rata-rata · margin
///   5. _KasShiftCard    — info kas (hanya saat sesi closed)
///   6. _CatatanCard     — catatan shift (opsional)
///   7. FinancialDetailsCard — breakdown keuangan
///   8. TopProdukCard    — top 5 produk
///   9. PeakHoursCard    — jam sibuk
///  10. LaporanActionButtons — export + audit
///  11. Tombol Tutup Shift / status sudah ditutup
///  12. Daftar 5 transaksi terbaru
class ShiftDashboardView extends StatelessWidget {
  // ── Data ringkasan ────────────────────────────────────────────
  final String labelSesi;
  final Map<String, dynamic> ringkasan;
  final List<Map<String, dynamic>> transaksiList;
  final List<Map<String, dynamic>> topProdukList;
  final List<Map<String, dynamic>> peakHoursData;

  // ── Status sesi ───────────────────────────────────────────────
  final bool isSesiOpen;
  final bool isSesiClosed;

  // ── Info kas (opsional, muncul saat sesi closed) ──────────────
  final double modalAwalKas;
  final double? ekspektasiKas;
  final double? kasFisikAkhir;
  final double? selisihKas;
  final String? catatanSelisih;
  final String? catatanHari;

  // ── Navigasi sesi ─────────────────────────────────────────────
  final bool adaSesiSebelumnya;
  final bool adaSesiSesudahnya;
  final VoidCallback onSesiSebelumnya;
  final VoidCallback onSesiSesudahnya;
  final List<Map<String, dynamic>> daftarSesi;
  final int sesiAktifId;
  final String Function(Map<String, dynamic>) labelUntukSesi;
  final void Function(int sessionId) onPilihSesi;

  // ── Tutup shift ───────────────────────────────────────────────
  final bool canTutupHari;
  final bool isSudahDitutup;
  final VoidCallback onTutupHari;

  // ── Export ────────────────────────────────────────────────────
  final VoidCallback onPdfPressed;
  final VoidCallback onWaPressed;
  final VoidCallback onCsvPressed;
  final VoidCallback onXlsxPressed;
  final VoidCallback onAuditPressed;

  const ShiftDashboardView({
    super.key,
    required this.labelSesi,
    required this.ringkasan,
    required this.transaksiList,
    required this.topProdukList,
    required this.peakHoursData,
    required this.isSesiOpen,
    required this.isSesiClosed,
    required this.modalAwalKas,
    this.ekspektasiKas,
    this.kasFisikAkhir,
    this.selisihKas,
    this.catatanSelisih,
    this.catatanHari,
    required this.adaSesiSebelumnya,
    required this.adaSesiSesudahnya,
    required this.onSesiSebelumnya,
    required this.onSesiSesudahnya,
    required this.daftarSesi,
    required this.sesiAktifId,
    required this.labelUntukSesi,
    required this.onPilihSesi,
    required this.canTutupHari,
    required this.isSudahDitutup,
    required this.onTutupHari,
    required this.onPdfPressed,
    required this.onWaPressed,
    required this.onCsvPressed,
    required this.onXlsxPressed,
    required this.onAuditPressed,
  });

  // ── Helpers ───────────────────────────────────────────────────

  String _fmt(num angka) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(angka);
  }

  double get _omzet => (ringkasan['total_revenue'] as num?)?.toDouble() ?? 0;
  double get _labaBersih => (ringkasan['net_profit'] as num?)?.toDouble() ?? 0;
  double get _labaKotor => (ringkasan['gross_profit'] as num?)?.toDouble() ?? 0;
  double get _hpp => (ringkasan['total_hpp'] as num?)?.toDouble() ?? 0;
  double get _beban => (ringkasan['total_loss'] as num?)?.toDouble() ?? 0;
  int get _totalTrx => (ringkasan['total_transactions'] as num?)?.toInt() ?? 0;
  double get _margin => _omzet > 0 ? (_labaBersih / _omzet) * 100 : 0;
  double get _avgTrx => _totalTrx > 0 ? _omzet / _totalTrx : 0;

  // ── Build ─────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isSesiOpen)
          _StatusBadge(
            label: 'Sesi Sedang Berjalan',
            icon: Icons.radio_button_checked,
            color: Colors.green,
            colorScheme: colorScheme,
          )
        else
          _StatusBadge(
            label: 'Sesi Sudah Ditutup',
            icon: Icons.lock_outline,
            color: colorScheme.onSurfaceVariant,
            colorScheme: colorScheme,
          ),
        const SizedBox(height: 12),

        HeroOmzetCard(
          omzet: _omzet,
          prevOmzet: 0,
          showComparison: false,
          periodLabel: labelSesi,
        ),
        const SizedBox(height: 12),

        // ── 4. Quick Stats ────────────────────────────────────────
        QuickStatsRow(
          jumlahTransaksi: _totalTrx,
          rataRata: _avgTrx,
          marginPersen: _margin,
        ),
        const SizedBox(height: 16),

        // ── 5. Info Kas (hanya saat sesi closed) ──────────────────
        if (isSesiClosed) ...[
          _SectionLabel(label: 'INFO KAS SHIFT', colorScheme: colorScheme),
          const SizedBox(height: 8),
          _KasShiftCard(
            modalAwalKas: modalAwalKas,
            ekspektasiKas: ekspektasiKas,
            kasFisikAkhir: kasFisikAkhir,
            selisihKas: selisihKas,
            catatanSelisih: catatanSelisih,
            colorScheme: colorScheme,
            fmt: _fmt,
          ),
          const SizedBox(height: 16),
        ],

        // ── 6. Catatan Shift ──────────────────────────────────────
        if (catatanHari != null && catatanHari!.trim().isNotEmpty) ...[
          _SectionLabel(label: 'CATATAN SHIFT', colorScheme: colorScheme),
          const SizedBox(height: 8),
          _CatatanCard(catatan: catatanHari!, colorScheme: colorScheme),
          const SizedBox(height: 16),
        ],

        // ── 7. Financial Breakdown ────────────────────────────────
        _SectionLabel(label: 'RINCIAN KEUANGAN', colorScheme: colorScheme),
        const SizedBox(height: 8),
        FinancialDetailsCard(
          omzet: _fmt(_omzet),
          hpp: _fmt(_hpp),
          labaKotor: _fmt(_labaKotor),
          beban: _fmt(_beban),
          labaBersih: _fmt(_labaBersih),
        ),
        const SizedBox(height: 16),

        // ── 8. Top Produk ─────────────────────────────────────────
        _SectionLabel(
          label: 'TOP 5 PRODUK SHIFT INI',
          colorScheme: colorScheme,
        ),
        const SizedBox(height: 8),
        TopProdukCard(produkList: topProdukList, maxItem: 5),
        const SizedBox(height: 16),

        // ── 9. Jam Sibuk ──────────────────────────────────────────
        _SectionLabel(label: 'JAM SIBUK TRANSAKSI', colorScheme: colorScheme),
        const SizedBox(height: 8),
        PeakHoursCard(peakHoursData: peakHoursData),
        const SizedBox(height: 16),

        // ── 10. Action Buttons ────────────────────────────────────
        LaporanActionButtons(
          showAudit: true,
          onPdfPressed: onPdfPressed,
          onWaPressed: onWaPressed,
          onCsvPressed: onCsvPressed,
          onXlsxPressed: onXlsxPressed,
          onAuditPressed: onAuditPressed,
        ),
        const SizedBox(height: 16),

        // ── 11. Tombol Tutup Shift ────────────────────────────────
        if (isSudahDitutup)
          ElevatedButton.icon(
            onPressed: null,
            icon: Icon(
              Icons.check_circle,
              size: 18,
              color: Colors.green.shade700,
            ),
            label: Text(
              'Shift Sudah Ditutup',
              style: TextStyle(
                color: Colors.green.shade700,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: ElevatedButton.styleFrom(
              disabledBackgroundColor: Colors.green.withValues(alpha: 0.12),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          )
        else if (canTutupHari)
          ElevatedButton.icon(
            onPressed: onTutupHari,
            icon: const Icon(Icons.lock_clock_outlined, size: 18),
            label: const Text(
              'Tutup Shift Ini',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.errorContainer,
              foregroundColor: colorScheme.onErrorContainer,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
          ),
        const SizedBox(height: 24),

        // ── 12. Transaksi Terbaru ─────────────────────────────────
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _SectionLabel(
              label: 'TRANSAKSI SHIFT INI',
              colorScheme: colorScheme,
            ),
            TextButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const RiwayatTransaksiScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.chevron_right, size: 16),
              label: const Text('Lihat Semua'),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        if (transaksiList.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                'Belum ada transaksi di shift ini.',
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
            ),
          ),

        ...transaksiList.take(5).map((trx) {
          final safeTrx = Map<String, dynamic>.from(trx);
          safeTrx['invoice_number'] = trx['invoice_number']?.toString() ?? '-';
          return TransactionCard(trx: safeTrx);
        }),
      ],
    );
  }
}

// =============================================================================
// HELPER WIDGETS
// =============================================================================

/// Navigator sesi — label di tengah + panah kiri/kanan + dropdown
class _SesiNavigator extends StatelessWidget {
  final String labelSesi;
  final bool adaSesiSebelumnya;
  final bool adaSesiSesudahnya;
  final VoidCallback onSesiSebelumnya;
  final VoidCallback onSesiSesudahnya;
  final List<Map<String, dynamic>> daftarSesi;
  final int sesiAktifId;
  final String Function(Map<String, dynamic>) labelUntukSesi;
  final void Function(int) onPilihSesi;
  final ColorScheme colorScheme;

  const _SesiNavigator({
    required this.labelSesi,
    required this.adaSesiSebelumnya,
    required this.adaSesiSesudahnya,
    required this.onSesiSebelumnya,
    required this.onSesiSesudahnya,
    required this.daftarSesi,
    required this.sesiAktifId,
    required this.labelUntukSesi,
    required this.onPilihSesi,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          icon: Icon(
            Icons.arrow_back_ios,
            size: 14,
            color: adaSesiSebelumnya
                ? colorScheme.onSurface
                : colorScheme.outlineVariant,
          ),
          onPressed: adaSesiSebelumnya ? onSesiSebelumnya : null,
        ),
        Expanded(
          child: GestureDetector(
            onTap: () => _showDropdown(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.schedule_outlined,
                    size: 14,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      labelSesi,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.keyboard_arrow_down,
                    size: 16,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
        IconButton(
          icon: Icon(
            Icons.arrow_forward_ios,
            size: 14,
            color: adaSesiSesudahnya
                ? colorScheme.onSurface
                : colorScheme.outlineVariant,
          ),
          onPressed: adaSesiSesudahnya ? onSesiSesudahnya : null,
        ),
      ],
    );
  }

  void _showDropdown(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _SesiDropdownSheet(
        daftarSesi: daftarSesi,
        sesiAktifId: sesiAktifId,
        labelUntukSesi: labelUntukSesi,
        onPilihSesi: onPilihSesi,
      ),
    );
  }
}

/// Bottom sheet dropdown daftar sesi
class _SesiDropdownSheet extends StatelessWidget {
  final List<Map<String, dynamic>> daftarSesi;
  final int sesiAktifId;
  final String Function(Map<String, dynamic>) labelUntukSesi;
  final void Function(int) onPilihSesi;

  const _SesiDropdownSheet({
    required this.daftarSesi,
    required this.sesiAktifId,
    required this.labelUntukSesi,
    required this.onPilihSesi,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.6,
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Pilih Shift',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              itemCount: daftarSesi.length,
              itemBuilder: (context, index) {
                final sesi = daftarSesi[index];
                final sessionId = (sesi['id'] as num).toInt();
                final isSelected = sessionId == sesiAktifId;
                final label = labelUntukSesi(sesi);

                return ListTile(
                  leading: Icon(
                    isSelected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: isSelected
                        ? colorScheme.primary
                        : colorScheme.outlineVariant,
                    size: 20,
                  ),
                  title: Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: isSelected
                          ? colorScheme.primary
                          : colorScheme.onSurface,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    onPilihSesi(sessionId);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Card info kas shift (hanya muncul kalau sesi sudah closed)
class _KasShiftCard extends StatelessWidget {
  final double modalAwalKas;
  final double? ekspektasiKas;
  final double? kasFisikAkhir;
  final double? selisihKas;
  final String? catatanSelisih;
  final ColorScheme colorScheme;
  final String Function(num) fmt;

  const _KasShiftCard({
    required this.modalAwalKas,
    this.ekspektasiKas,
    this.kasFisikAkhir,
    this.selisihKas,
    this.catatanSelisih,
    required this.colorScheme,
    required this.fmt,
  });

  @override
  Widget build(BuildContext context) {
    final adaSelisih = selisihKas != null && selisihKas != 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          _KasRow(
            label: 'Modal awal kas',
            value: fmt(modalAwalKas),
            colorScheme: colorScheme,
          ),
          if (ekspektasiKas != null)
            _KasRow(
              label: 'Ekspektasi kas',
              value: fmt(ekspektasiKas!),
              colorScheme: colorScheme,
            ),
          if (kasFisikAkhir != null)
            _KasRow(
              label: 'Kas fisik akhir',
              value: fmt(kasFisikAkhir!),
              colorScheme: colorScheme,
              bold: true,
            ),
          if (selisihKas != null) ...[
            const Divider(height: 16),
            _KasRow(
              label: 'Selisih kas',
              value: adaSelisih
                  ? '${fmt(selisihKas!.abs())} ${selisihKas! > 0 ? "(lebih)" : "(kurang)"}'
                  : 'Pas ✓',
              colorScheme: colorScheme,
              valueColor: adaSelisih ? colorScheme.error : Colors.green,
              bold: true,
            ),
            if (adaSelisih && catatanSelisih != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Catatan: ',
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        catatanSelisih!,
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onSurface,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _KasRow extends StatelessWidget {
  final String label;
  final String value;
  final ColorScheme colorScheme;
  final bool bold;
  final Color? valueColor;

  const _KasRow({
    required this.label,
    required this.value,
    required this.colorScheme,
    this.bold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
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
              fontWeight: bold ? FontWeight.bold : FontWeight.w500,
              color: valueColor ?? colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _CatatanCard extends StatelessWidget {
  final String catatan;
  final ColorScheme colorScheme;

  const _CatatanCard({required this.catatan, required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Text(
        catatan,
        style: TextStyle(
          fontSize: 13,
          color: colorScheme.onSurface,
          fontStyle: FontStyle.italic,
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final ColorScheme colorScheme;

  const _StatusBadge({
    required this.label,
    required this.icon,
    required this.color,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  final ColorScheme colorScheme;

  const _SectionLabel({required this.label, required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        color: colorScheme.onSurfaceVariant,
        fontSize: 11,
        fontWeight: FontWeight.bold,
        letterSpacing: 0.8,
      ),
    );
  }
}
