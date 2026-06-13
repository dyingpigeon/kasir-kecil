import 'package:flutter/material.dart';
import 'package:kasir_kecil/screens/produk/tambah_jasa_screen.dart';

class TambahProdukScreen extends StatelessWidget {
  const TambahProdukScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // 💡 Mengambil ColorScheme dari tema global aplikasi
    final colorScheme = Theme.of(context).colorScheme;
    
    // Pemetaan warna background dan card menggunakan semantic colors
    final backgroundColor = colorScheme.surface;
    final cardColor = colorScheme.surfaceContainerHighest; // atau surfaceVariant

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, size: 18, color: colorScheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Tambah Produk",
          style: TextStyle(
            fontSize: 18, 
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              "Pilih cara menambahkan produk baru:",
              style: TextStyle(
                color: colorScheme.onSurfaceVariant, // Pengganti Colors.grey
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 16),

            // 1. MENU OPSI: PILIH DARI DATABASE FMCG
            _buildMenuCard(
              context: context,
              cardColor: cardColor,
              colorScheme: colorScheme,
              icon: Icons.add_box,
              iconColor: colorScheme.primary, // Memakai warna utama aplikasi
              iconBgColor: colorScheme.primaryContainer, // Warna background container menyesuaikan primary
              title: "Pilih dari database FMCG",
              subtitle: "Cari dari ribuan produk yang sudah tersedia",
              onTap: () {
                // TODO: Navigasi ke halaman pencarian database FMCG kamu
              },
            ),
            const SizedBox(height: 12),

            // 2. MENU OPSI: SCAN BARCODE PRODUK
            _buildMenuCard(
              context: context,
              cardColor: cardColor,
              colorScheme: colorScheme,
              icon: Icons.qr_code_scanner,
              iconColor: colorScheme.tertiary, // Menggunakan warna tersier/aksen (biasanya biru/ungu di Material 3)
              iconBgColor: colorScheme.tertiaryContainer,
              title: "Scan barcode produk",
              subtitle: "Arahkan kamera ke barcode barang",
              onTap: () {
                // TODO: Panggil fungsi kamera / scanner barcode
              },
            ),
            const SizedBox(height: 24),

            // 3. TOMBOL BAWAH: TAMBAH LAYANAN JASA (OUTLINED STYLE)
            OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const TambahJasaScreen()),
                );
              },
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: BorderSide(color: colorScheme.outlineVariant, width: 1), // Pengganti white24
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: Icon(Icons.add, size: 20, color: colorScheme.onSurface),
              label: Text(
                "Tambah layanan jasa",
                style: TextStyle(
                  color: colorScheme.onSurface, // Pengganti Colors.white
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // REUSABLE WIDGET: UNTUK KARTU PILIHAN CARA TAMBAH BARANG
  Widget _buildMenuCard({
    required BuildContext context,
    required Color cardColor,
    required ColorScheme colorScheme, // 💡 Tambahkan parameter colorScheme
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colorScheme.outlineVariant), // Pengganti white10
        ),
        child: Row(
          children: [
            // Kontainer Ikon Visual Kiri
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: iconBgColor.withOpacity(0.4),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 26),
            ),
            const SizedBox(width: 16),

            // Deskripsi Menu (Tengah)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface, // Pengganti Colors.white
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12, 
                      color: colorScheme.onSurfaceVariant, // Pengganti Colors.grey
                    ),
                  ),
                ],
              ),
            ),

            // Petunjuk Aksi Klik (Chevron Kanan)
            Icon(
              Icons.chevron_right,
              color: colorScheme.onSurfaceVariant.withOpacity(0.5), // Pengganti white.withOpacity(0.3)
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}