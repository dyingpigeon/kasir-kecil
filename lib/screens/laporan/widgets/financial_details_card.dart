import 'package:flutter/material.dart';
import 'dashed_divider.dart';

// ==========================================
// KARTU RINCIAN KEUANGAN (HPP, Laba, dll)
// ==========================================
class FinancialDetailsCard extends StatelessWidget {
  const FinancialDetailsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _FinRow(label: "Omzet produk", value: "Rp 287.500"),
          _FinRow(label: "HPP (FIFO)", value: "−Rp 198.300", isGrey: true),
          const SizedBox(height: 8),
          _FinRow(label: "Laba kotor", value: "Rp 89.200", isBold: true),
          _FinRow(
            label: "Beban kerugian",
            value: "−Rp 7.500",
            valueColor: Colors.redAccent,
          ),
          const SizedBox(height: 8),
          _FinRow(
            label: "Laba bersih",
            value: "Rp 81.700",
            isBold: true,
            valueColor: Colors.green,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12.0),
            child: DashedDivider(),
          ),
          const Text(
            "Rp 45.000 dari 3 transaksi kalkulator tidak masuk perhitungan laba",
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _FinRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  final bool isGrey;
  final Color? valueColor;

  const _FinRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.isGrey = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isGrey ? Colors.grey : Colors.white,
              fontSize: 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? Colors.white,
              fontSize: 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
