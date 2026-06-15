import 'package:flutter/material.dart';
import 'package:kasir_kecil/screens/kasir/widgets/product_card_item.dart'; // Pastikan path impor ini benar

class KeranjangSection extends StatelessWidget {
  final List<Map<String, dynamic>> keranjang;
  final Function(int) onHapusItem;

  // 💡 TAMBAHAN PARAMETER: Untuk mendukung interaksi langsung di dalam laci
  final Function(int index, double qty) onUpdateQty;
  final VoidCallback
  onAddAction; // Callback memicu penambahan item umum (+1) jika dibutuhkan
  final VoidCallback
  onKurangAction; // Callback memicu pengurangan item umum (-1)
  final VoidCallback onBayarTap; // Tombol Bayar Langsung dari Laci

  const KeranjangSection({
    super.key,
    required this.keranjang,
    required this.onHapusItem,
    required this.onUpdateQty,
    required this.onBayarTap,
    required this.onAddAction,
    required this.onKurangAction,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // =======================================================================
        // 1. AREA DAFTAR ITEM (MENGGUNAKAN PRODUCT CARD ITEM)
        // =======================================================================
        Expanded(
          child: keranjang.isEmpty
              ? Center(
                  child: Text(
                    "Keranjang Kosong",
                    style: TextStyle(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 16,
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  itemCount: keranjang.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 4),
                  itemBuilder: (context, index) {
                    final item = keranjang[index];
                    final int qtyInt = (item['qty'] as num).toInt();
                    final isJasa = item['product_type'] == 'service';

                    // Di dalam keranjang, asumsi stok maksimal aman/sudah terhitung dari data master
                    return ProductCardItem(
                      name: item['product_name'] ?? "Unknown",
                      barcode:
                          "-", // Opsional jika ingin diisi data barcode asli
                      unit: "",
                      stock: isJasa
                          ? 999
                          : 99, // Sebagai placeholder pengaman di UI laci
                      price:
                          "Rp ${(item['sell_price'] as num).toStringAsFixed(0)}",
                      iconData: isJasa
                          ? Icons.design_services
                          : Icons.inventory_2_outlined,
                      iconColor: isJasa
                          ? colorScheme.tertiary
                          : colorScheme.primary,
                      cartQty: qtyInt,

                      // Hubungkan aksi langsung menggunakan index baris keranjang yang aktif
                      onAddTap: () {
                        onUpdateQty(index, (qtyInt + 1).toDouble());
                      },
                      onRemoveTap: () {
                        onUpdateQty(index, (qtyInt - 1).toDouble());
                      },
                      onQtyTap: (int angkaBaru) {
                        onUpdateQty(index, angkaBaru.toDouble());
                      },
                    );
                  },
                ),
        ),

        const SizedBox(height: 16),

        // =======================================================================
        // 2. TOMBOL INSTAN BAYAR LANGSUNG (LAYAKNYA STICKY CHECKOUT BAR)
        // =======================================================================
        if (keranjang.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 16.0),
            child: ElevatedButton(
              onPressed: onBayarTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 2,
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.shopping_cart_checkout),
                  SizedBox(width: 8),
                  Text(
                    "BAYAR",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
