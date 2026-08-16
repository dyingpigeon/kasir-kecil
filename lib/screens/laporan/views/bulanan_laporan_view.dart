import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kasir_kecil/screens/laporan/widgets/laporan_action_buttons.dart';
import '../widgets/bar_chart_widget.dart';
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
  final bool isPeriodClosed; // 🟢 Tambahan baru untuk mendeteksi arsip
  final VoidCallback onTutupBuku;

  final VoidCallback onPdfPressed;
  final VoidCallback onWaPressed;
  final VoidCallback onCsvPressed;
  final VoidCallback onXlsxPressed;
  // final VoidCallback onAuditPressed;

  const MonthlyLaporanView({
    super.key,
    required this.dateLabel,
    required this.ringkasan,
    required this.topProducts,
    required this.dailySummaries,
    required this.onPrevMonth,
    required this.onNextMonth,
    required this.canTutupBuku,
    required this.isPeriodClosed, // 🟢 Wajib diisi dari screen
    required this.onTutupBuku,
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
        // ── Header Navigasi Bulan ──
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
            Row(
              children: [
                if (isPeriodClosed)
                  const Padding(
                    padding: EdgeInsets.only(right: 6),
                    child: Icon(Icons.lock, size: 14, color: Colors.green),
                  ),
                Text(
                  dateLabel,
                  style: TextStyle(
                    color: colorScheme.onSurface,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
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

        // ── Metrik Utama ──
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

        // ── Chart ──
        if (dailySummaries.isNotEmpty)
          BarChartWidget(
            title: "Tren Omzet Harian",
            labels: chartLabels,
            heights: chartHeights,
            showLegend: false,
            barWidth: 20,
          ),
        const SizedBox(height: 16),

        // ── Top Produk ──
        TopProductsList(title: "TOP PRODUK TERLARIS", products: topProducts),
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

        // ── Riwayat Harian ──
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

        const SizedBox(height: 24),

        // 💡 TOMBOL TUTUP BUKU DINAMIS
        if (isPeriodClosed)
          ElevatedButton.icon(
            onPressed: null, // Dinonaktifkan
            icon: Icon(
              Icons.check_circle,
              size: 18,
              color: Colors.green.shade700,
            ),
            label: Text(
              "Buku Telah Ditutup (Arsip Permanen)",
              style: TextStyle(
                color: Colors.green.shade700,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: ElevatedButton.styleFrom(
              disabledBackgroundColor: Colors.green.withValues(alpha: 0.15),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          )
        else if (canTutupBuku)
          ElevatedButton.icon(
            onPressed: onTutupBuku,
            icon: const Icon(Icons.lock_outline, size: 18),
            label: const Text(
              "Kunci & Tutup Buku Sekarang",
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
          )
        else
          ElevatedButton.icon(
            onPressed: null, // Dinonaktifkan
            icon: const Icon(Icons.hourglass_empty, size: 18),
            label: const Text(
              "Tutup Buku (Menunggu Pergantian Bulan)",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
      ],
    );
  }
}
