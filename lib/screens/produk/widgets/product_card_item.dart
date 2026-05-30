import 'package:flutter/material.dart';
import 'package:kasir_kecil/widgets/card.dart';

import 'dart:math' as math;

class ProductCardItem extends StatelessWidget {
  final String name;
  final String barcode;
  final String unit;
  final int stock;
  final int activeBatches;
  final String price;
  final IconData iconData;
  final Color iconColor;
  final VoidCallback? onCardTap;

  const ProductCardItem({
    super.key,
    required this.name,
    required this.barcode,
    required this.unit,
    required this.stock,
    required this.activeBatches,
    required this.price,
    required this.iconData,
    required this.iconColor,
    required this.onCardTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // ==========================================
    // LOGIKA WARNA STOK DINAMIS (KONSISTEN)
    // ==========================================
    Color stockColor;
    if (stock <= 0) {
      stockColor = colorScheme.error; // Merah (Habis)
    } else if (stock <= 5) {
      stockColor = Colors.orange; // Oranye (Menipis)
    } else {
      stockColor = Colors.green; // Hijau (Aman)
    }

    // 🔴 RETURNING BASE TEMPLATE DENGAN SLOT COMPOSITION
    return BaseProductCard(
      name: name,
      barcode: barcode,
      unit: unit,
      price: price,
      iconData: iconData,
      iconColor: iconColor,
      onTap: onCardTap ?? () {},
      showAddButton: false, // 🔴 Sesuai UX: Menu stok tidak butuh tombol +
      showChevron: true,
      stockInfo:
          null, // 🔴 Sesuai gambar: Info stok ditaruh di dalam barisan progress bar bawah
      // 🔴 REKAYASA FOOTER SECARA DINAMIS DI SINI
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Baris teks informasi sisa stok & jumlah batch aktif
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "$stock $unit",
                style: TextStyle(
                  color: stockColor,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                "$activeBatches batch aktif",
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Render potongan-potongan Segmented Progress Bar
          Row(
            children: List.generate(math.max(1, activeBatches), (index) {
              return Expanded(
                child: Container(
                  height: 6,
                  margin: EdgeInsets.only(
                    right: index == math.max(1, activeBatches) - 1 ? 0 : 4,
                  ),
                  decoration: BoxDecoration(
                    color: stock <= 0
                        ? stockColor.withOpacity(0.3)
                        : stockColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
