import 'package:flutter/material.dart';

class CustomHeader extends StatelessWidget {
  // 1. Tentukan variabel apa saja yang bisa berubah
  final String title;
  final String subtitle;
  final Widget?
  actionButton; // Pakai ? karena mungkin tidak semua halaman punya tombol
  final Widget?
  customButton; // Pakai ? karena mungkin tidak semua halaman punya tombol

  // 2. Masukkan ke dalam Constructor
  const CustomHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.actionButton,
    this.customButton,
  });

  @override
  Widget build(BuildContext context) {
    // 🔴 AMBIL SKEMA WARNA DARI TEMA AKTIF
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Menggunakan Expanded agar kolom teks mengalah dan tidak menghimpit tombol jika layar sempit
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  // 🔴 Ganti dari Colors.white menjadi warna onSurface dinamis
                  color: colorScheme.onSurface,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              // const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  // 🔴 Ganti dari Colors.white.withOpacity menjadi warna turunan onSurfaceVariant
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        // const SizedBox(width: 8), // Beri jarak aman antara teks dan tombol
        // Jika ada actionButton/customButton, tampilkan.
        if (actionButton != null) actionButton!,
        if (customButton != null) ...[const SizedBox(width: 8), customButton!],
      ],
    );
  }
}
