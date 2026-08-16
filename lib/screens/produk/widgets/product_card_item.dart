import 'package:flutter/material.dart';
import 'package:kasir_kecil/widgets/card.dart'; // 💡 Pastikan path ke BaseProductCard baru benar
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
  final double fifoRatio;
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
    required this.fifoRatio,
    required this.onCardTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // ==========================================
    // LOGIKA WARNA STOK DINAMIS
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
      title: name,
      subtitle: barcode,
      leadingIcon: iconData,
      leadingIconColor: iconColor,
      onTap: onCardTap,
      showShadow: true,
      
      // 💡 Trailing diisi dengan Teks Harga dan Ikon Panah (Chevron)
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.center,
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
          const SizedBox(width: 8),
          Icon(
            Icons.chevron_right,
            color: colorScheme.onSurface.withOpacity(0.5),
          ),
        ],
      ),

      // 🔴 REKAYASA FOOTER SECARA DINAMIS DI SINI (Grafik Bar FIFO)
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
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                "$activeBatches batch aktif",
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 10,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // 💡 PROGRESS BAR 100% AKURAT SECARA FISIK BERDASARKAN FIFO
          Row(
            children: List.generate(math.max(1, activeBatches), (index) {
              double segmentFill = 0.0;

              if (stock > 0) {
                // Logika FIFO: Hanya bar pertama (indeks 0) yang rasionya berkurang mundur.
                // Bar antrean di belakangnya (indeks > 0) statusnya masih utuh penuh (1.0).
                segmentFill = (index == 0) ? fifoRatio : 0.0;
              }


              return Expanded(
                child: Container(
                  height: 6,
                  margin: EdgeInsets.only(
                    right: index == math.max(1, activeBatches) - 1 ? 0 : 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white10, // Background area bar kosong
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: segmentFill, // Mengkerut secara real-time mengikuti database
                    child: Container(
                      decoration: BoxDecoration(
                        color: stockColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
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