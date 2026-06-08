import 'package:flutter/material.dart';
import '../widgets/bar_chart_widget.dart';
import '../widgets/financial_details_card.dart';
import '../widgets/laporan_action_buttons.dart';
import '../widgets/metric_card.dart';
import '../widgets/top_products_list.dart';
import '../widgets/transaction_card.dart';

// ==========================================
// VIEW: TAHUNAN
// ==========================================
class YearlyLaporanView extends StatelessWidget {
  final List<Map<String, dynamic>> topProducts;
  const YearlyLaporanView({super.key, required this.topProducts});

  @override
  Widget build(BuildContext context) {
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
              "2026",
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
                title: "Omzet 2026",
                value: "Rp 21,4 jt",
                subtitle: "Jan-Mei",
                subtitleColor: Colors.green,
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: MetricCard(
                title: "Laba bersih",
                value: "Rp 5,6 jt",
                subtitle: "margin 26%",
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const BarChartWidget(
          title: "Omzet per bulan — 2026",
          labels: ["Jan", "Feb", "Mar", "Apr", "Mei"],
          heights: [4, 5, 5, 4, 8],
          showLegend: false,
          barWidth: 45,
        ),
        const SizedBox(height: 16),
        TopProductsList(title: "TOP PRODUK 2026", products: topProducts),
        const SizedBox(height: 16),
        const LaporanActionButtons(showAudit: false),
      ],
    );
  }
}