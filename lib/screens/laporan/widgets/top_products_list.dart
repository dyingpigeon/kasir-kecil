import 'package:flutter/material.dart';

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

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant), // 💡 Ditambahkan border tipis agar senada dengan kartu lainnya
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: colorScheme.onSurfaceVariant, // 💡 Pengganti Colors.grey
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ...products.asMap().entries.map((entry) {
            int idx = entry.key + 1;
            var prod = entry.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: Row(
                children: [
                  SizedBox(
                    width: 24,
                    child: Text(
                      "$idx",
                      style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 14),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      prod['name'],
                      style: TextStyle(
                        color: colorScheme.onSurface, // 💡 Pengganti Colors.white
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    prod['qty'],
                    style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 70,
                    child: Text(
                      prod['total'],
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: colorScheme.onSurface, // 💡 Pengganti Colors.white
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