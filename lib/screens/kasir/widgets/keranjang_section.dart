import 'package:flutter/material.dart';
import 'package:kasir_kecil/screens/kasir/widgets/product_card_item.dart'; // Pastikan path impor ini benar

class KeranjangSection extends StatelessWidget {
  final List<Map<String, dynamic>> keranjang;
  final Function(int) onHapusItem;
  final Function(int index, double qty) onUpdateQty;
  final VoidCallback onAddAction;
  final VoidCallback onKurangAction;
  final VoidCallback onBayarTap;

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

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // =======================================================================
          // 1. AREA DAFTAR ITEM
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
                    separatorBuilder: (context, index) => const SizedBox(
                      height: 8,
                    ), // 💡 Jarak sedikit dilebarkan
                    itemBuilder: (context, index) {
                      final item = keranjang[index];
                      final int qtyInt = (item['qty'] as num).toInt();
                      final isJasa = item['product_type'] == 'service';

                      // 🔴 AMBIL DATA RINCIAN HARGA DARI CONTROLLER
                      final String? rincianHarga = item['rincian_harga'];

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ProductCardItem(
                            name: item['product_name'] ?? "Unknown",
                            barcode: "-",
                            unit: "",
                            stock: isJasa ? 999 : 99,
                            price:
                                "Rp ${(item['sell_price'] as num).toStringAsFixed(0)}",
                            iconData: isJasa
                                ? Icons.design_services
                                : Icons.inventory_2_outlined,
                            iconColor: isJasa
                                ? colorScheme.tertiary
                                : colorScheme.primary,
                            cartQty: qtyInt,
                            onAddTap: () {
                              onUpdateQty(index, (qtyInt + 1).toDouble());
                            },
                            onRemoveTap: () {
                              onUpdateQty(index, (qtyInt - 1).toDouble());
                            },
                            onQtyTap: (int angkaBaru) {
                              onUpdateQty(index, angkaBaru.toDouble());
                            },
                          ),

                          // 🔴 TAMPILKAN KOTAK INFO JIKA MENGGUNAKAN HARGA CAMPURAN
                          if (rincianHarga != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.orange.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: Colors.orange.withOpacity(0.5),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.info_outline,
                                      size: 14,
                                      color: Colors.deepOrange[800],
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        "Harga Campur: $rincianHarga",
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.deepOrange[900],
                                          height: 1.3,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
          ),

          const SizedBox(height: 16),

          // =======================================================================
          // 2. TOMBOL INSTAN BAYAR LANGSUNG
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
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
