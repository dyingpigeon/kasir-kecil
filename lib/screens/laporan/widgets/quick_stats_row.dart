import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Baris 3 metrik ringkas di bawah HeroOmzetCard:
/// [Transaksi] [Rata-rata] [Margin]
///
/// Sengaja dibuat compact — label kecil, value bold, tanpa shadow besar.
class QuickStatsRow extends StatelessWidget {
  final int jumlahTransaksi;
  final double rataRata;
  final double marginPersen;

  const QuickStatsRow({
    super.key,
    required this.jumlahTransaksi,
    required this.rataRata,
    required this.marginPersen,
  });

  String _fmtRupiah(num angka) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(angka);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        _StatChip(
          label: 'Transaksi',
          value: '$jumlahTransaksi',
          icon: Icons.receipt_long_outlined,
          colorScheme: colorScheme,
        ),
        const SizedBox(width: 8),
        _StatChip(
          label: 'Rata-rata',
          value: '${_fmtRupiah(rataRata)}',
          icon: Icons.trending_flat_rounded,
          colorScheme: colorScheme,
        ),
        const SizedBox(width: 8),
        _StatChip(
          label: 'Margin',
          value: '${marginPersen.toStringAsFixed(1)}%',
          icon: Icons.pie_chart_outline_rounded,
          colorScheme: colorScheme,
          highlight: marginPersen > 0,
        ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final ColorScheme colorScheme;
  final bool highlight;

  const _StatChip({
    required this.label,
    required this.value,
    required this.icon,
    required this.colorScheme,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 13, color: colorScheme.onSurfaceVariant),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: highlight
                    ? Colors.green.shade600
                    : colorScheme.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
