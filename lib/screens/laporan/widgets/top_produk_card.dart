import 'package:flutter/material.dart';
import 'package:intl/intl.dart';


/// Menampilkan top N produk terlaris hari ini.
/// Data dari controller.topProdukList (sudah ORDER BY total_omzet DESC LIMIT 10).
/// Kita tampilkan 5 teratas saja di dashboard.
class TopProdukCard extends StatelessWidget {
  final List<Map<String, dynamic>> produkList;
  final int maxItem;

  const TopProdukCard({super.key, required this.produkList, this.maxItem = 5});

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
    final items = produkList.take(maxItem).toList();

    if (items.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: Text(
            'Belum ada data produk.',
            style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13),
          ),
        ),
      );
    }

    // Cari omzet tertinggi untuk proporsi bar
    final double maxOmzet =
        (items.first['total_omzet'] as num?)?.toDouble() ?? 1;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(items.length, (i) {
          final p = items[i];
          final nama = (p['product_name'] ?? '-').toString();
          final omzetProduk = (p['total_omzet'] as num?)?.toDouble() ?? 0;
          final qty = (p['total_qty'] as num?)?.toDouble() ?? 0;
          final qtyStr = qty == qty.truncateToDouble()
              ? qty.toInt().toString()
              : qty.toStringAsFixed(1);

          final ratio = maxOmzet > 0 ? (omzetProduk / maxOmzet) : 0.0;

          // Warna rank 1 lebih menonjol
          final isTop = i == 0;

          return Padding(
            padding: EdgeInsets.only(bottom: i < items.length - 1 ? 12 : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Rank badge
                    Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isTop
                            ? colorScheme.primary
                            : colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isTop
                              ? colorScheme.onPrimary
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Nama produk
                    Expanded(
                      child: Text(
                        nama,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isTop
                              ? FontWeight.w600
                              : FontWeight.normal,
                          color: colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Omzet
                    Text(
                      _fmt(omzetProduk),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: isTop
                            ? colorScheme.primary
                            : colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                // Progress bar proporsi + qty
                Row(
                  children: [
                    const SizedBox(width: 32),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: ratio.toDouble(),
                          minHeight: 4,
                          backgroundColor: colorScheme.surfaceContainerHighest,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            isTop
                                ? colorScheme.primary
                                : colorScheme.primary.withValues(alpha: 0.4),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$qtyStr×',
                      style: TextStyle(
                        fontSize: 11,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
