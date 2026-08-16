import 'package:flutter/material.dart';

// ==========================================
// GRAFIK BATANG (BAR CHART) - SCROLLABLE
// ==========================================
class BarChartWidget extends StatelessWidget {
  final String title;
  final List<String> labels;
  final List<int> heights;
  final bool showLegend;
  final double barWidth;

  const BarChartWidget({
    super.key,
    required this.title,
    required this.labels,
    required this.heights,
    required this.showLegend,
    this.barWidth = 32,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // Buat item-item barnya terlebih dahulu
    final barItems = List.generate(heights.length, (index) {
      final isLast = index == heights.length - 1;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4.0), // Spasi antar bar
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Flexible(
              child: Container(
                width: barWidth,
                height: heights[index] * 8.0,
                decoration: BoxDecoration(
                  color: isLast
                      ? colorScheme.primary
                      : colorScheme.surfaceContainerHighest,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: barWidth + 8,
              child: Text(
                labels[index],
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 10,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    });

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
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
            style: TextStyle(
              color: colorScheme.onSurfaceVariant,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),

          // 🟢 Bungkus dengan SizedBox & SingleChildScrollView agar bisa digeser ke samping
          SizedBox(
            height: 120, // Sedikit dinaikkan untuk keamanan label
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: barItems,
              ),
            ),
          ),

          if (showLegend) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  "Periode lalu",
                  style: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 16),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  "Periode aktif",
                  style: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
