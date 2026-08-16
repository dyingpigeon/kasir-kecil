import 'package:flutter/material.dart';

class FinancialDetailsCard extends StatelessWidget {
  final String omzet;
  final String hpp;
  final String labaKotor;
  final String beban;
  final String labaBersih;

  const FinancialDetailsCard({
    super.key,
    required this.omzet,
    required this.hpp,
    required this.labaKotor,
    required this.beban,
    required this.labaBersih,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        // border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _FinRow(
            label: "Omzet produk",
            value: omzet,
            colorScheme: colorScheme,
          ),
          _FinRow(
            label: "HPP (FIFO)",
            value: "−$hpp",
            isGrey: true,
            colorScheme: colorScheme,
          ),
          const SizedBox(height: 8),
          _FinRow(
            label: "Laba kotor",
            value: labaKotor,
            isBold: true,
            colorScheme: colorScheme,
          ),
          _FinRow(
            label: "Beban kerugian",
            value: "−$beban",
            valueColor: colorScheme.error,
            colorScheme: colorScheme,
          ),
          const SizedBox(height: 8),
          _FinRow(
            label: "Laba bersih",
            value: labaBersih,
            isBold: true,
            isSuccess: true,
            colorScheme: colorScheme,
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
  final bool isSuccess;
  final Color? valueColor;
  final ColorScheme colorScheme;

  const _FinRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.isGrey = false,
    this.isSuccess = false,
    this.valueColor,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    final labelColor = isGrey
        ? colorScheme.onSurfaceVariant
        : colorScheme.onSurface;
    Color actualValueColor = colorScheme.onSurface;
    if (valueColor != null) {
      actualValueColor = valueColor!;
    } else if (isSuccess) {
      actualValueColor = Colors.green;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: labelColor,
              fontSize: 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: actualValueColor,
              fontSize: 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
