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
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title, // Menggunakan variabel title
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              subtitle, // Menggunakan variabel subtitle
              style: TextStyle(
                color: Colors.white.withOpacity(0.6),
                fontSize: 14,
              ),
            ),
          ],
        ),
        // Jika ada actionButton, tampilkan. Jika tidak, tampilkan kotak kosong.
        actionButton ?? const SizedBox(),
        customButton ?? const SizedBox(),
      ],
    );
  }
}
