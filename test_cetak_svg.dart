import 'dart:io';
// Pastikan path import ini sesuai dengan nama project Flutter kamu di pubspec.yaml
// Misalnya jika nama projectmu "kasir_kecil", maka:
import 'package:kasir_kecil/utils/struk_template.dart'; 

void main() {
  print("Memulai proses pembuatan SVG Struk...");

  // 1. Siapkan Data Tiruan (Mock Data) layaknya dari KasirController
  Map<String, dynamic> dataDummy = {
    'invoice': 'INV-TEST-2026',
    'total_belanja': 45000,
    'uang_diterima': 50000,
    'kembalian': 5000,
    'keranjang': [
      {
        'product_name': 'Indomie Goreng Spesial',
        'qty': 2,
        'sell_price': 3500,
        'subtotal': 7000
      },
      {
        'product_name': 'Beras Maknyus 5Kg',
        'qty': 1,
        'sell_price': 38000,
        'subtotal': 38000
      }
    ]
  };

  try {
    // 2. Jalankan fungsi perakit SVG dari file utils kita
    final hasilRakit = StrukTemplate.rakitStrukSvg(dataDummy);
    final String svgString = hasilRakit['svg_string'];
    final int kalkulasiTinggi = hasilRakit['height'];

    print("Berhasil merakit teks SVG! (Tinggi total: $kalkulasiTinggi px)");

    // 3. Simpan string tersebut menjadi file fisik .svg di laptop
    // File ini akan terbuat di direktori tempat kamu menjalankan terminal
    final File fileSvg = File('preview_struk_58mm.svg');
    fileSvg.writeAsStringSync(svgString);

    print("✅ BERHASIL! File disimpan di: ${fileSvg.absolute.path}");
    print("Silakan buka file 'preview_struk_58mm.svg' tersebut menggunakan Google Chrome/Browser lainnya.");

  } catch (e) {
    print("❌ Terjadi kesalahan: $e");
  }
}