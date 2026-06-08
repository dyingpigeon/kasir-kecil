import 'package:flutter/material.dart';
import '../widgets/financial_details_card.dart';
import '../widgets/laporan_action_buttons.dart';
import '../widgets/metric_card.dart';
import '../widgets/transaction_card.dart';

// ==========================================
// VIEW: HARIAN & KEMARIN
// ==========================================
class DailyLaporanView extends StatelessWidget {
  final List<Map<String, dynamic>> transactions;
  const DailyLaporanView({super.key, required this.transactions});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(
            "Minggu, 29 Mei 2026",
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: MetricCard(
                title: "Omzet",
                value: "Rp 287.500",
                subtitle: "+12% vs kemarin",
                subtitleColor: colorScheme.error,
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: MetricCard(
                title: "Laba bersih",
                value: "Rp 81.700",
                subtitle: "margin 28%",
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
                value: "24",
                subtitle: "avg Rp 11.979",
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: MetricCard(
                title: "Item terjual",
                value: "61",
                subtitle: "18 produk",
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const FinancialDetailsCard(),
        const SizedBox(height: 16),
        const LaporanActionButtons(showAudit: true),
        const SizedBox(height: 24),
        const Text(
          "TRANSAKSI",
          style: TextStyle(
            color: Colors.grey,
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        ...transactions.map((trx) => TransactionCard(trx: trx)),
      ],
    );
  }
}
