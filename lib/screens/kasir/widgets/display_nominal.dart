import 'package:flutter/material.dart';

class DisplayNominal extends StatelessWidget {
  final String nominal;

  const DisplayNominal({super.key, required this.nominal});

  @override
  Widget build(BuildContext context) {
    // 🔴 AMBIL TEMA DARI CONTEXT
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        // Gunakan warna 'surface' (putih di light, navy di dark)
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        // Tambahkan border tipis agar terlihat seperti kotak panel yang rapi
        border: Border.all(color: colorScheme.outline.withOpacity(0.2)),
        // (Opsional) Tambahkan bayangan tipis agar panel menonjol
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withOpacity(0.05),
            offset: const Offset(0, 4),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Nominal transaksi",
            // Warna teks sekunder (abu-abu dinamis yang menyesuaikan tema)
            style: TextStyle(
              color: colorScheme.onSurface.withOpacity(0.6),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "Rp $nominal",
            style: TextStyle(
              // Gunakan warna onSurface (Hitam di light, Putih di dark)
              // Atau kamu bisa ganti ke colorScheme.primary jika ingin angkanya berwarna Teal!
              color: colorScheme.onSurface,
              fontSize: 36,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "3 item - kembalian Rp 7.500", // (Teks statis sementara)
            style: TextStyle(
              // Warna abu-abu transparan yang aman di semua mode
              color: colorScheme.onSurface.withOpacity(0.4),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
