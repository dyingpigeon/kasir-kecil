import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../widgets/bar_chart_widget.dart';
import '../widgets/laporan_action_buttons.dart';
import '../widgets/metric_card.dart';
import '../widgets/top_products_list.dart';

// ==========================================
// VIEW: TAHUNAN
// ==========================================
class YearlyLaporanView extends StatelessWidget {
  final String dateLabel;
  final Map<String, dynamic> ringkasan;
  final List<Map<String, dynamic>> topProducts;
  final List<Map<String, dynamic>> monthlySummaries;
  final VoidCallback onPrevYear;
  final VoidCallback onNextYear;

  final VoidCallback onPdfPressed;
  final VoidCallback onWaPressed;
  final VoidCallback onCsvPressed;
  final VoidCallback onXlsxPressed;
  // final VoidCallback onAuditPressed;

  const YearlyLaporanView({
    super.key,
    required this.dateLabel,
    required this.ringkasan,
    required this.topProducts,
    required this.monthlySummaries,
    required this.onPrevYear,
    required this.onNextYear,

    required this.onPdfPressed,
    required this.onWaPressed,
    required this.onCsvPressed,
    required this.onXlsxPressed,
    // required this.onAuditPressed,
  });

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

    final omzet = (ringkasan['total_revenue'] as num?)?.toDouble() ?? 0.0;
    final labaBersih = (ringkasan['net_profit'] as num?)?.toDouble() ?? 0.0;
    final margin = omzet > 0 ? (labaBersih / omzet) * 100 : 0.0;

    // Normalisasi data grafik tahunan (omzet per bulan)
    final List<String> chartLabels = monthlySummaries
        .map((e) => e['date'].toString())
        .toList();
    final List<int> chartHeights = monthlySummaries.map((e) {
      final val =
          double.tryParse(
            e['total'].toString().replaceAll(RegExp(r'[^0-9.]'), ''),
          ) ??
          0.0;
      return (val / 100000).clamp(1, 10).toInt();
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: Icon(
                Icons.arrow_back_ios,
                size: 14,
                color: colorScheme.onSurfaceVariant,
              ),
              onPressed: onPrevYear,
            ),
            Text(
              dateLabel,
              style: TextStyle(
                color: colorScheme.onSurface,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            IconButton(
              icon: Icon(
                Icons.arrow_forward_ios,
                size: 14,
                color: colorScheme.onSurfaceVariant,
              ),
              onPressed: onNextYear,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: MetricCard(
                title: "Omzet Tahun $dateLabel",
                value: _fmt(omzet),
                subtitle: "Akumulasi tahunan",
                subtitleColor: colorScheme.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MetricCard(
                title: "Laba Bersih",
                value: _fmt(labaBersih),
                subtitle: "margin ${margin.toStringAsFixed(1)}%",
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (monthlySummaries.isNotEmpty)
          BarChartWidget(
            title: "Omzet per Bulan — $dateLabel",
            labels: chartLabels,
            heights: chartHeights,
            showLegend: false,
            barWidth: 40,
          ),
        const SizedBox(height: 16),
        TopProductsList(
          title: "TOP PRODUK TAHUN $dateLabel",
          products: topProducts,
        ),
        const SizedBox(height: 16),

        LaporanActionButtons(
          // showAudit: true,
          onPdfPressed: onPdfPressed,
          onWaPressed: onWaPressed,
          onCsvPressed: onCsvPressed,
          onXlsxPressed: onXlsxPressed,
          // onAuditPressed: onAuditPressed,
        ),
        const SizedBox(height: 24),
        // const LaporanActionButtons(showAudit: false),
      ],
    );
  }
}
