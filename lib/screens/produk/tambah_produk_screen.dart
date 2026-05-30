import 'package:flutter/material.dart';
import 'package:kasir_kecil/screens/produk/tambah_jasa_screen.dart';

class TambahProdukScreen extends StatelessWidget {
  const TambahProdukScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Menyelaraskan dengan palet warna dark premium Padeharang
    final backgroundColor = const Color(0xFF121216);
    final cardColor = const Color(0xFF1E1E24);
    final theme = ThemeData.dark();

    return Theme(
      data: theme,
      child: Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          backgroundColor: backgroundColor,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 18),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            "Tambah Produk",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "Pilih cara menambahkan produk baru:",
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 16),

              // 1. MENU OPSI: PILIH DARI DATABASE FMCG
              _buildMenuCard(
                context: context,
                cardColor: cardColor,
                icon: Icons.add_box,
                iconColor: const Color(
                  0xFFD4E157,
                ), // Kuning kehijauan lembut khas kardus/box
                iconBgColor: const Color(0xFF2C3E2B),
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
                icon: Icons.qr_code_scanner,
                iconColor: Colors.blueAccent,
                iconBgColor: const Color(0xFF1A237E),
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
                    context, // Butuh context agar Flutter tahu posisi layarnya di mana
                    MaterialPageRoute(builder: (context) => TambahJasaScreen()),
                  );
                  // TODO: Form tambah produk non-fisik (Jasa)
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: const BorderSide(color: Colors.white24, width: 1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.add, size: 20, color: Colors.white),
                label: const Text(
                  "Tambah layanan jasa",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // REUSABLE WIDGET: UNTUK KARTU PILIHAN CARA TAMBAH BARANG
  Widget _buildMenuCard({
    required BuildContext context,
    required Color cardColor,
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
          border: Border.all(color: Colors.white10),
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
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),

            // Petunjuk Aksi Klik (Chevron Kanan)
            Icon(
              Icons.chevron_right,
              color: Colors.white.withOpacity(0.3),
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}
