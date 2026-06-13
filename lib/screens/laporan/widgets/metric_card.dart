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
    this.subtitleColor = Colors.grey, // Fallback bawaan
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // Mapping warna bawaan ke colorScheme agar konsisten
    final actualSubtitleColor = subtitleColor == Colors.grey ? colorScheme.onSurfaceVariant : subtitleColor;
    final actualValueColor = valueColor ?? colorScheme.onSurface;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant), // 💡 Ditambahkan border tipis agar lebih berdimensi
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title, 
            style: TextStyle(
              color: colorScheme.onSurfaceVariant, 
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: actualValueColor, // 💡 Mengikuti onSurface atau warna kustom
            ),
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                color: actualSubtitleColor, 
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }
}