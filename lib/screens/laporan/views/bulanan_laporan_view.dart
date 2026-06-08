import 'package:flutter/material.dart';
import '../widgets/bar_chart_widget.dart';
import '../widgets/financial_details_card.dart';
import '../widgets/laporan_action_buttons.dart';
import '../widgets/metric_card.dart';
import '../widgets/top_products_list.dart';
import '../widgets/transaction_card.dart';


// ==========================================
// VIEW: BULANAN
// ==========================================
class MonthlyLaporanView extends StatelessWidget {
  final List<Map<String, dynamic>> topProducts;
  final List<Map<String, dynamic>> dailySummaries;

  const MonthlyLaporanView({
    super.key,
    required this.topProducts,
    required this.dailySummaries,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: const Icon(
                Icons.arrow_back_ios,
                size: 14,
                color: Colors.grey,
              ),
              onPressed: () {},
            ),
            const Text(
              "Mei 2026",
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            IconButton(
              icon: const Icon(
                Icons.arrow_forward_ios,
                size: 14,
                color: Colors.grey,
              ),
              onPressed: () {},
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Row(
          children: [
            Expanded(
              child: MetricCard(
                title: "Omzet bulan ini",
                value: "Rp 4,2 jt",
                subtitle: "+8% vs Apr",
                subtitleColor: Colors.green,
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: MetricCard(
                title: "Laba bersih",
                value: "Rp 1,1 jt",
                subtitle: "margin 26%",
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Row(
          children: [
            Expanded(
              child: MetricCard(
                title: "Transaksi",
                value: "312",
                subtitle: "avg Rp 13.461",
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: MetricCard(
                title: "Beban kerugian",
                value: "Rp 42.500",
                subtitle: "5 kejadian",
                subtitleColor: Colors.redAccent,
                valueColor: Colors.redAccent,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const BarChartWidget(
          title: "Omzet harian — Mei 2026",
          labels: ["1", "5", "10", "15", "20", "25", "29"],
          heights: [4, 6, 3, 7, 6, 9, 8],
          showLegend: true,
        ),
        const SizedBox(height: 16),
        TopProductsList(title: "TOP PRODUK BULAN INI", products: topProducts),
        const SizedBox(height: 16),
        ...dailySummaries.map((day) {
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      day['date'],
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      day['tx'],
                      style: const TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                  ],
                ),
                Text(
                  day['total'],
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          );
        }),
        Center(
          child: TextButton(
            onPressed: () {},
            child: const Text(
              "Lihat semua transaksi bulan ini →",
              style: TextStyle(
                color: Colors.grey,
                decoration: TextDecoration.underline,
                fontSize: 13,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        const LaporanActionButtons(showAudit: true),
        const SizedBox(height: 24),
        Center(
          child: TextButton(
            onPressed: () {},
            child: const Text(
              "Tutup buku Mei 2026",
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }
}