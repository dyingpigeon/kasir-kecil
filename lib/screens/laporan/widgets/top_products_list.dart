import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// ==========================================
// DAFTAR TOP PRODUK
// ==========================================
class TopProductsList extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> products;

  const TopProductsList({
    super.key,
    required this.title,
    required this.products,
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

    if (products.isEmpty) {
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
        child: Center(
          child: Text(
            'Belum ada data produk terlaris.',
            style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13),
          ),
        ),
      );
    }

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
          const SizedBox(height: 16),
          ...products.asMap().entries.map((entry) {
            int idx = entry.key + 1;
            var prod = entry.value;

            // 🟢 Null Safety + Support Multiple Key Schemes
            final String name = (prod['product_name'] ?? prod['name'] ?? '-')
                .toString();

            final double qtyNum =
                (prod['total_qty'] as num?)?.toDouble() ??
                (prod['qty'] is num ? (prod['qty'] as num).toDouble() : 0.0);
            final String qtyStr = prod['qty'] is String
                ? prod['qty']
                : '${qtyNum == qtyNum.truncateToDouble() ? qtyNum.toInt() : qtyNum.toStringAsFixed(1)}x';

            final double omzetNum =
                (prod['total_omzet'] as num?)?.toDouble() ?? 0.0;
            final String omzetStr = prod['total'] is String
                ? prod['total']
                : _fmt(omzetNum);

            return Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: Row(
                children: [
                  SizedBox(
                    width: 24,
                    child: Text(
                      "$idx",
                      style: TextStyle(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      name,
                      style: TextStyle(
                        color: colorScheme.onSurface,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    qtyStr,
                    style: TextStyle(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 80,
                    child: Text(
                      omzetStr,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: colorScheme.onSurface,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
