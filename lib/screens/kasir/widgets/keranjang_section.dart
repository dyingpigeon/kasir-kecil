import 'package:flutter/material.dart';

class KeranjangSection extends StatelessWidget {
  // Terima data keranjang dan fungsi hapus dari layar utama
  final List<Map<String, dynamic>> keranjang;
  final Function(int) onHapusItem;

  const KeranjangSection({
    super.key,
    required this.keranjang,
    required this.onHapusItem,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200, // Batasi tinggi keranjang agar tidak memakan seluruh layar
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: keranjang.isEmpty
          ? const Center(
              child: Text(
                "Keranjang Kosong",
                style: TextStyle(color: Colors.white54, fontSize: 16),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(8.0),
              itemCount: keranjang.length,
              separatorBuilder: (context, index) =>
                  const Divider(color: Colors.white12),
              itemBuilder: (context, index) {
                final item = keranjang[index];
                return ListTile(
                  title: Text(
                    item['product_name'], // Nama produk ("Item Manual")
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(
                    "${item['qty']} x Rp ${item['sell_price']}", // Misal: 1 x Rp 7500
                    style: const TextStyle(color: Colors.white70),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        "Rp ${item['subtotal']}",
                        style: const TextStyle(
                          color: Colors.tealAccent,
                          fontSize: 16,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.redAccent,
                        ),
                        onPressed: () => onHapusItem(index), // Tombol hapus
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
