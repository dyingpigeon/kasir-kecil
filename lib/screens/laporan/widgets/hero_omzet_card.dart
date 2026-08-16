import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Kartu utama dashboard — omzet hari ini dalam ukuran besar,
/// dilengkapi badge perbandingan vs hari sebelumnya (↑↓%).
///
/// Pakai di bagian paling atas DailyDashboardView.
class HeroOmzetCard extends StatelessWidget {
  final double omzet;
  final double prevOmzet;
  final bool showComparison;
  final String periodLabel; // "Hari ini" / "Kemarin"

  const HeroOmzetCard({
    super.key,
    required this.omzet,
    required this.prevOmzet,
    required this.showComparison,
    required this.periodLabel,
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

    // Hitung persentase perubahan
    final double delta = prevOmzet > 0
        ? ((omzet - prevOmzet) / prevOmzet) * 100
        : 0;
    final bool naik = delta >= 0;
    final bool adaPrev = prevOmzet > 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            colorScheme.primary,
            colorScheme.primary.withValues(alpha: 0.85),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label periode
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Omzet · $periodLabel',
                style: TextStyle(
                  color: colorScheme.onPrimary.withValues(alpha: 0.8),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              // Badge comparison
              if (showComparison && adaPrev)
                _ComparisonBadge(delta: delta, naik: naik),
            ],
          ),

          const SizedBox(height: 10),

          // Angka omzet — BESAR
          Text(
            _fmt(omzet),
            style: TextStyle(
              color: colorScheme.onPrimary,
              fontSize: 34,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.5,
            ),
          ),

          // Keterangan prev omzet
          if (showComparison && adaPrev) ...[
            const SizedBox(height: 6),
            Text(
              'vs ${_fmt(prevOmzet)} kemarin',
              style: TextStyle(
                color: colorScheme.onPrimary.withValues(alpha: 0.65),
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ComparisonBadge extends StatelessWidget {
  final double delta;
  final bool naik;

  const _ComparisonBadge({required this.delta, required this.naik});

  @override
  Widget build(BuildContext context) {
    final bg = naik
        ? Colors.green.withValues(alpha: 0.25)
        : Colors.red.withValues(alpha: 0.25);
    final fg = naik ? Colors.greenAccent.shade100 : Colors.red.shade100;
    final icon = naik
        ? Icons.arrow_upward_rounded
        : Icons.arrow_downward_rounded;
    final sign = naik ? '+' : '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 3),
          Text(
            '$sign${delta.toStringAsFixed(1)}%',
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
