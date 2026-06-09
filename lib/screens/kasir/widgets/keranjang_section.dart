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
    // 🔴 1. Ambil skema warna dari tema aktif
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      height: 200, // Batasi tinggi keranjang agar tidak memakan seluruh layar
      decoration: BoxDecoration(
        // 2. Background menyesuaikan tema (Putih / Navy Grey)
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        // Border tipis yang menyesuaikan warna outline tema
        border: Border.all(color: colorScheme.outline.withValues(alpha: 0.2)),
      ),
      child: keranjang.isEmpty
          ? Center(
              child: Text(
                "Keranjang Kosong",
                // 3. Teks placeholder pakai warna sekunder agar tidak terlalu mencolok
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 16,
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(8.0),
              itemCount: keranjang.length,
              separatorBuilder: (context, index) => Divider(
                // Divider dinamis menyesuaikan tema
                color: colorScheme.outline.withOpacity(0.2),
              ),
              itemBuilder: (context, index) {
                final item = keranjang[index];
                return ListTile(
                  title: Text(
                    item['product_name'], // Nama produk ("Item Manual")
                    style: TextStyle(
                      // 4. Teks utama dinamis (Hitam/Putih)
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(
                    "${item['qty']} x Rp ${item['sell_price']}",
                    style: TextStyle(
                      // Teks sub dinamis (Abu-abu)
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        "Rp ${item['subtotal']}",
                        style: TextStyle(
                          // 5. Harga total item pakai warna Teal/Turquoise dari tema
                          color: colorScheme.primary,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.delete_outline,
                          // 6. Ikon hapus otomatis menyesuaikan warna error (Merah) dari tema
                          color: colorScheme.error,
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
