import 'package:flutter/material.dart';
import '../widgets/bar_chart_widget.dart';
import '../widgets/laporan_action_buttons.dart';
import '../widgets/metric_card.dart';
import '../widgets/top_products_list.dart';

// ==========================================
// VIEW: BULANAN
// ==========================================
class MonthlyLaporanView extends StatelessWidget {
  final String dateLabel;
  final Map<String, dynamic> ringkasan;
  final List<Map<String, dynamic>> topProducts;
  final List<Map<String, dynamic>> dailySummaries;
  final VoidCallback onPrevMonth;
  final VoidCallback onNextMonth;
  final bool canTutupBuku;
  final VoidCallback onTutupBuku;

  const MonthlyLaporanView({
    super.key,
    required this.dateLabel,
    required this.ringkasan,
    required this.topProducts,
    required this.dailySummaries,
    required this.onPrevMonth,
    required this.onNextMonth,
    required this.canTutupBuku,
    required this.onTutupBuku,
  });

  String _fmt(double angka) {
    if (angka >= 1000000)
      return 'Rp ${(angka / 1000000).toStringAsFixed(1)} jt';
    if (angka >= 1000) return 'Rp ${(angka / 1000).toStringAsFixed(0)} rb';
    return 'Rp ${angka.toStringAsFixed(0)}';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final omzet = (ringkasan['total_revenue'] as num?)?.toDouble() ?? 0.0;
    final labaBersih = (ringkasan['net_profit'] as num?)?.toDouble() ?? 0.0;
    final margin = omzet > 0 ? (labaBersih / omzet) * 100 : 0.0;

    // Ekstrak data untuk keperluan BarChartWidget
    final List<String> chartLabels = dailySummaries
        .map((e) => e['date'].toString().split('-').last)
        .toList();
    final List<int> chartHeights = dailySummaries.map((e) {
      final val =
          double.tryParse(
            e['total'].toString().replaceAll(RegExp(r'[^0-9.]'), ''),
          ) ??
          0.0;
      return (val / 10000).clamp(1, 10).toInt();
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
              onPressed: onPrevMonth,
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
              onPressed: onNextMonth,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: MetricCard(
                title: "Omzet Bulan Ini",
                value: _fmt(omzet),
                subtitle: "Total kotor",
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
        if (dailySummaries.isNotEmpty)
          BarChartWidget(
            title: "Tren Omzet Harian — $dateLabel",
            labels: chartLabels,
            heights: chartHeights,
            showLegend: false,
            barWidth: 20,
          ),
        const SizedBox(height: 16),
        TopProductsList(title: "TOP PRODUK $dateLabel", products: topProducts),
        const SizedBox(height: 16),

        // Riwayat list rangkuman hari singkat
        ...dailySummaries.map((day) {
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      day['date'],
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Rangkuman harian",
                      style: TextStyle(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                Text(
                  day['total'],
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 8),
        // const LaporanActionButtons(showAudit: true),

        // 💡 TOMBOL TUTUP BUKU – SELALU MUNCUL, TAPI DISABLED JIKA CAN'T
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: canTutupBuku ? onTutupBuku : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: canTutupBuku
                ? colorScheme.errorContainer
                : colorScheme.surfaceContainerHighest,
            foregroundColor: canTutupBuku
                ? colorScheme.onErrorContainer
                : colorScheme.onSurfaceVariant,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            elevation: 0,
          ),
          child: Text(
            "Kunci & Tutup Buku $dateLabel",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: canTutupBuku
                  ? colorScheme.onErrorContainer
                  : colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
