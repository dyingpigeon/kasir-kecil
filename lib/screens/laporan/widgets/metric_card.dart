import 'package:flutter/material.dart';

// ==========================================
// KARTU METRIK RINGKASAN
// ==========================================
class MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final Color subtitleColor;
  final Color? valueColor;

  const MetricCard({
    super.key,
    required this.title,
    required this.value,
    this.subtitle = "",
    this.subtitleColor = Colors.grey,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final actualSubtitleColor = subtitleColor == Colors.grey
        ? colorScheme.onSurfaceVariant
        : subtitleColor;
    final actualValueColor = valueColor ?? colorScheme.onSurface;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        // border: Border.all(
        //   color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        // ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: actualValueColor,
            ),
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(color: actualSubtitleColor, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}
