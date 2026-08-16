import 'package:flutter/material.dart';

import 'package:intl/intl.dart';

import '../widgets/hero_omzet_card.dart';
import '../widgets/quick_stats_row.dart';
import '../widgets/financial_details_card.dart';
import '../widgets/top_produk_card.dart';
import '../widgets/laporan_action_buttons.dart';
import '../widgets/transaction_card.dart';
import '../riwayat_transaksi_screen.dart';
import '../widgets/peak_hours_card.dart';
import '../widgets/low_stock_warning_card.dart';

class DailyDashboardView extends StatelessWidget {
  final String dateLabel;
  final Map<String, dynamic> ringkasan;
  final List<Map<String, dynamic>> transactions;
  final List<Map<String, dynamic>> topProdukList;

  final List<Map<String, dynamic>> lowStockProducts;
  final List<Map<String, dynamic>> peakHoursData;

  final VoidCallback onPdfPressed;
  final VoidCallback onWaPressed;
  final VoidCallback onCsvPressed;
  final VoidCallback onXlsxPressed;
  final VoidCallback onAuditPressed;

  const DailyDashboardView({
    super.key,
    required this.dateLabel,
    required this.ringkasan,
    required this.transactions,
    required this.topProdukList,
    required this.onPdfPressed,
    required this.onWaPressed,
    required this.onCsvPressed,
    required this.onXlsxPressed,
    required this.onAuditPressed,
    required this.lowStockProducts,
    required this.peakHoursData,
  });

  // ─── Helper format ────────────────────────────────────────────────────────

  String _fmt(num angka) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(angka);
  }

  // ─── Ekstrak data ─────────────────────────────────────────────────────────

  double get _omzet => (ringkasan['total_revenue'] as num?)?.toDouble() ?? 0;
  double get _labaBersih => (ringkasan['net_profit'] as num?)?.toDouble() ?? 0;
  double get _labaKotor => (ringkasan['gross_profit'] as num?)?.toDouble() ?? 0;
  double get _hpp => (ringkasan['total_hpp'] as num?)?.toDouble() ?? 0;
  double get _beban => (ringkasan['total_loss'] as num?)?.toDouble() ?? 0;
  int get _totalTrx => (ringkasan['total_transactions'] as num?)?.toInt() ?? 0;
  double get _prevOmzet => (ringkasan['prev_omzet'] as num?)?.toDouble() ?? 0;
  bool get _showComparison => ringkasan['show_comparison'] == true;
  double get _margin => _omzet > 0 ? (_labaBersih / _omzet) * 100 : 0;
  double get _avgTrx => _totalTrx > 0 ? _omzet / _totalTrx : 0;

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Tanggal ──────────────────────────────────────────────────────────
        Center(
          child: Text(
            dateLabel,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: 14),

        // ── 1. Hero Omzet ────────────────────────────────────────────────────
        HeroOmzetCard(
          omzet: _omzet,
          prevOmzet: _prevOmzet,
          showComparison: _showComparison,
          periodLabel: dateLabel,
        ),
        const SizedBox(height: 12),

        // ── 2. Quick Stats ───────────────────────────────────────────────────
        QuickStatsRow(
          jumlahTransaksi: _totalTrx,
          rataRata: _avgTrx,
          marginPersen: _margin,
        ),
        const SizedBox(height: 16),

        LowStockWarningCard(lowStockList: lowStockProducts),
        const SizedBox(height: 16),

        // ── 3. Financial Breakdown ───────────────────────────────────────────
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

        // ── 4. Top Produk ────────────────────────────────────────────────────
        _SectionLabel(label: 'TOP 5 PRODUK HARI INI', colorScheme: colorScheme),
        const SizedBox(height: 8),
        TopProdukCard(produkList: topProdukList, maxItem: 5),
        const SizedBox(height: 16),

        _SectionLabel(label: 'JAM SIBUK TRANSAKSI', colorScheme: colorScheme),
        const SizedBox(height: 8),
        PeakHoursCard(peakHoursData: peakHoursData),
        const SizedBox(height: 16),

        // ── 5. Action Buttons ────────────────────────────────────────────────
        LaporanActionButtons(
          showAudit: true,
          onPdfPressed: onPdfPressed,
          onWaPressed: onWaPressed,
          onCsvPressed: onCsvPressed,
          onXlsxPressed: onXlsxPressed,
          onAuditPressed: onAuditPressed,
        ),
        const SizedBox(height: 24),

        // ── 6. Transaksi Terbaru ─────────────────────────────────────────────
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _SectionLabel(label: 'TRANSAKSI TERBARU', colorScheme: colorScheme),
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

        if (transactions.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                'Belum ada transaksi hari ini.',
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
            ),
          ),

        ...transactions.take(5).map((trx) {
          final safeTrx = Map<String, dynamic>.from(trx);
          safeTrx['invoice_number'] = trx['invoice_number']?.toString() ?? '-';
          return TransactionCard(trx: safeTrx);
        }),
      ],
    );
  }
}

// ─── Helper widget label section ──────────────────────────────────────────────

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
