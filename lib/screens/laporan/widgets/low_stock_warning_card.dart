import 'package:flutter/material.dart';

class LowStockWarningCard extends StatelessWidget {
  final List<Map<String, dynamic>> lowStockList;

  const LowStockWarningCard({super.key, required this.lowStockList});

  @override
  Widget build(BuildContext context) {
    if (lowStockList.isEmpty) return const SizedBox.shrink();

    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: Colors.amber,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Perhatian: ${lowStockList.length} Produk Stok Kritis!',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...lowStockList.take(3).map((item) {
            final name = item['product_name'] ?? '-';
            final stock = item['stock_qty'] ?? item['stock'] ?? 0;
            final min = item['min_stock'] ?? 0;
            final unit = item['unit'] ?? '';

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '• $name',
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    'Sisa: $stock $unit (Min: $min)',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.amber,
                    ),
                  ),
                ],
              ),
            );
          }),
          if (lowStockList.length > 3) ...[
            const SizedBox(height: 4),
            Text(
              'Dan ${lowStockList.length - 3} produk lainnya...',
              style: TextStyle(
                fontSize: 11,
                fontStyle: FontStyle.italic,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
