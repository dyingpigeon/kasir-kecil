import 'package:flutter/material.dart';

class BaseProductCard extends StatelessWidget {
  final String name;
  final String barcode;
  final String unit;
  final String price;
  final IconData iconData;
  final Color iconColor;
  final VoidCallback onTap;
  final Widget? footer;
  final bool showAddButton; // 🔴 Opsi menampilkan ikon +
  final int? stockInfo; // 🔴 Opsi menampilkan teks stok (jika ada)
  final bool showChevron;

  const BaseProductCard({
    super.key,
    required this.name,
    required this.barcode,
    required this.unit,
    required this.price,
    required this.iconData,
    required this.iconColor,
    required this.onTap,
    this.footer,
    this.showAddButton = false, // Default false
    this.stockInfo, // Default null
    this.showChevron = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colorScheme.outline.withOpacity(0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                // Icon Produk
                Container(
                  // width: 45,
                  // height: 45,
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(iconData, color: iconColor, size: 16),
                ),
                const SizedBox(width: 8),

                // Nama & Barcode
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (stockInfo != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          "Stok: $stockInfo · $unit",
                          style: TextStyle(
                            color: colorScheme.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // Harga & Tombol +
                Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          price,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    // 🔴 Ikon Chevron untuk sinyal "bisa ditekan"
                    if (showChevron) ...[
                      const SizedBox(width: 8),
                      Icon(
                        Icons.chevron_right,
                        color: colorScheme.onSurface.withOpacity(0.5),
                      ),
                    ],
                    SizedBox(width: 12),
                    if (showAddButton) ...[
                      const SizedBox(height: 6),
                      Icon(
                        Icons.add_circle,
                        color: colorScheme.primary,
                        size: 12,
                      ),
                    ],
                  ],
                ),
              ],
            ),

            // Slot Footer (untuk progress bar batch)
            if (footer != null) ...[const SizedBox(height: 12), footer!],
          ],
        ),
      ),
    );
  }
}
