import 'package:flutter/material.dart';
import 'package:kasir_kecil/widgets/card.dart';

class ProductCardItem extends StatelessWidget {
  final String name;
  final String barcode;
  final String unit;
  final int stock;
  final String price;
  final IconData iconData;
  final Color iconColor;
  final VoidCallback onAddTap;

  const ProductCardItem({
    super.key,
    required this.name,
    required this.barcode,
    required this.unit,
    required this.stock,
    required this.price,
    required this.iconData,
    required this.iconColor,
    required this.onAddTap,
  });

  @override
  // Widget build(BuildContext context) {
  //   final colorScheme = Theme.of(context).colorScheme;
  //   final isOutOfStock = stock <= 0;
  //   return Container(
  //     padding: const EdgeInsets.all(12),
  //     decoration: BoxDecoration(
  //       color: colorScheme.surface,
  //       borderRadius: BorderRadius.circular(16),
  //       border: Border.all(color: colorScheme.outline.withOpacity(0.2)),
  //     ),
  //     child: Row(
  //       children: [
  //         // 1. Ikon / Gambar Produk
  //         Container(
  //           width: 50,
  //           height: 50,
  //           decoration: BoxDecoration(
  //             color: iconColor.withOpacity(
  //               0.2,
  //             ), // Background transparan dari warna ikon
  //             borderRadius: BorderRadius.circular(12),
  //           ),
  //           child: Icon(iconData, color: iconColor, size: 28),
  //         ),
  //         const SizedBox(width: 16),
  //         // 2. Info Produk (Tengah)
  //         Expanded(
  //           child: Column(
  //             crossAxisAlignment: CrossAxisAlignment.start,
  //             children: [
  //               Text(
  //                 name,
  //                 style: TextStyle(
  //                   color: colorScheme.onSurface,
  //                   fontSize: 16,
  //                   fontWeight: FontWeight.bold,
  //                 ),
  //               ),
  //               const SizedBox(height: 4),
  //               // Baris Barcode, Satuan, dan Badge Stok
  //               Wrap(
  //                 crossAxisAlignment: WrapCrossAlignment.center,
  //                 spacing: 6,
  //                 children: [
  //                   Text(
  //                     "$barcode · $unit",
  //                     style: TextStyle(
  //                       color: colorScheme.onSurfaceVariant,
  //                       fontSize: 12,
  //                     ),
  //                   ),
  //                   // Kapsul Stok
  //                   Container(
  //                     padding: const EdgeInsets.symmetric(
  //                       horizontal: 6,
  //                       vertical: 2,
  //                     ),
  //                     decoration: BoxDecoration(
  //                       color: isOutOfStock
  //                           ? colorScheme.error.withOpacity(0.1)
  //                           : Colors.green.withOpacity(
  //                               0.1,
  //                             ), // Hijau aman statis
  //                       borderRadius: BorderRadius.circular(8),
  //                       border: Border.all(
  //                         color: isOutOfStock
  //                             ? colorScheme.error
  //                             : Colors.green,
  //                       ),
  //                     ),
  //                     child: Text(
  //                       "$stock $unit",
  //                       style: TextStyle(
  //                         color: isOutOfStock
  //                             ? colorScheme.error
  //                             : Colors.green,
  //                         fontSize: 10,
  //                         fontWeight: FontWeight.bold,
  //                       ),
  //                     ),
  //                   ),
  //                 ],
  //               ),
  //             ],
  //           ),
  //         ),
  //         // 3. Harga dan Tombol Tambah (Kanan)
  //         Column(
  //           crossAxisAlignment: CrossAxisAlignment.end,
  //           children: [
  //             Text(
  //               price,
  //               style: TextStyle(
  //                 color: colorScheme.onSurface,
  //                 fontSize: 16,
  //                 fontWeight: FontWeight.bold,
  //               ),
  //             ),
  //             const SizedBox(height: 8),
  //             InkWell(
  //               onTap: onAddTap,
  //               borderRadius: BorderRadius.circular(8),
  //               child: Container(
  //                 padding: const EdgeInsets.all(4),
  //                 decoration: BoxDecoration(
  //                   color: colorScheme.surfaceVariant,
  //                   borderRadius: BorderRadius.circular(8),
  //                 ),
  //                 child: Icon(
  //                   Icons.add,
  //                   color: colorScheme.onSurfaceVariant,
  //                   size: 20,
  //                 ),
  //               ),
  //             ),
  //           ],
  //         ),
  //       ],
  //     ),
  //   );
  // }
  Widget build(BuildContext context) {
    return BaseProductCard(
      name: name,
      barcode: barcode,
      unit: unit,
      price: price,
      iconData: iconData,
      iconColor: iconColor,
      onTap: onAddTap,
      stockInfo: stock,
      showAddButton: true,
      footer: null, // Kosongkan footer
    );
  }
}
