// Lokasi file: lib/utils/struk_template.dart

class StrukTemplate {
  /// Merakit data transaksi menjadi format String XML SVG
  /// Mengunci lebar kertas di 384 pixel (standar printer 58mm)
  static Map<String, dynamic> rakitStrukSvg(Map<String, dynamic> data) {
    double y = 0; // Kursor koordinat vertikal
    String elemenSvg = ""; // Penampung baris instruksi SVG

    // --- HELPER FONT ---
    // font-family="monospace" memastikan spasi karakter presisi
    // Ditambahkan stroke dan stroke-width agar garis cetak pada thermal printer jauh lebih tebal
    const String fontNormal =
        'font-size="20" font-family="monospace" font-weight="bold" fill="black" stroke="black" stroke-width="0.8"';

    const String fontBold =
        'font-size="24" font-family="monospace" font-weight="900" fill="black" stroke="black" stroke-width="1.5"';

    // 1. HEADER TOKO
    y += 30;
    elemenSvg +=
        '<text x="192" y="$y" text-anchor="middle" $fontBold>Padaherang Copy Center</text>\n';
    y += 24;
    elemenSvg +=
        '<text x="192" y="$y" text-anchor="middle" $fontNormal>Jl. Sepakat Komplek Padaherang</text>\n';
    y += 20;
    elemenSvg +=
        '<text x="192" y="$y" text-anchor="middle" $fontNormal>Telp: 085888888888</text>\n';

    // Garis pembatas
    y += 24;
    elemenSvg +=
        '<text x="0" y="$y" $fontNormal>================================</text>\n';

    // 2. INFO INVOICE
    final invoice = data['invoice'] ?? 'INV-XXXX';
    final tgl = DateTime.now().toString().substring(0, 16);
    y += 24;
    elemenSvg += '<text x="0" y="$y" $fontNormal>Nota : $invoice</text>\n';
    y += 24;
    elemenSvg += '<text x="0" y="$y" $fontNormal>Tgl  : $tgl</text>\n';
    y += 24;
    elemenSvg += '<text x="0" y="$y" $fontNormal>Kasir: Admin</text>\n';

    // Garis pembatas
    y += 24;
    elemenSvg +=
        '<text x="0" y="$y" $fontNormal>--------------------------------</text>\n';

    // 3. LOOPING DAFTAR BELANJA
    List keranjang = data['keranjang'] ?? [];
    for (var item in keranjang) {
      String name = item['product_name'] ?? 'Item';
      int qty = (item['qty'] as num).toInt();
      int price = (item['sell_price'] as num).toInt();
      int subtotal = (item['subtotal'] as num).toInt();

      y += 24;
      // Nama produk rata kiri
      elemenSvg += '<text x="0" y="$y" $fontNormal>$name</text>\n';

      y += 24;
      // Qty x Harga (Rata Kiri, digeser sedikit pakai spasi)
      elemenSvg += '<text x="0" y="$y" $fontNormal>  $qty x Rp $price</text>\n';
      // Subtotal (Rata Kanan di x=384)
      elemenSvg +=
          '<text x="384" y="$y" text-anchor="end" $fontNormal>Rp $subtotal</text>\n';
    }

    // Garis pembatas
    y += 24;
    elemenSvg +=
        '<text x="0" y="$y" $fontNormal>--------------------------------</text>\n';

    // 4. RINGKASAN PEMBAYARAN
    int totalBelanja = (data['total_belanja'] as num? ?? 0).toInt();
    int uangDiterima = (data['uang_diterima'] as num? ?? 0).toInt();
    int kembalian = (data['kembalian'] as num? ?? 0).toInt();

    y += 24;
    elemenSvg += '<text x="0" y="$y" $fontBold>TOTAL</text>\n';
    elemenSvg +=
        '<text x="384" y="$y" text-anchor="end" $fontBold>Rp $totalBelanja</text>\n';

    y += 24;
    elemenSvg += '<text x="0" y="$y" $fontNormal>BAYAR</text>\n';
    elemenSvg +=
        '<text x="384" y="$y" text-anchor="end" $fontNormal>Rp $uangDiterima</text>\n';

    y += 24;
    elemenSvg += '<text x="0" y="$y" $fontNormal>KEMBALI</text>\n';
    elemenSvg +=
        '<text x="384" y="$y" text-anchor="end" $fontNormal>Rp $kembalian</text>\n';

    // Garis pembatas
    y += 24;
    elemenSvg +=
        '<text x="0" y="$y" $fontNormal>================================</text>\n';

    // 5. FOOTER
    y += 30;
    elemenSvg +=
        '<text x="192" y="$y" text-anchor="middle" $fontNormal>TERIMA KASIH</text>\n';
    y += 20;
    elemenSvg +=
        '<text x="192" y="$y" text-anchor="middle" $fontNormal>BARANG YANG SUDAH DIBELI</text>\n';
    y += 20;
    elemenSvg +=
        '<text x="192" y="$y" text-anchor="middle" $fontNormal>TIDAK DAPAT DITUKAR KEMBALI</text>\n';

    // Tambah padding bawah agar kertas gulung punya sisa ruang aman sebelum dirobek
    y += 60;

    // 6. BUNGKUS KE DALAM TAG SVG UTAMA
    String finalSvgString =
        '''
    <svg width="384" height="${y.toInt()}" xmlns="http://www.w3.org/2000/svg">
      <rect width="100%" height="100%" fill="white"/>
      $elemenSvg
    </svg>
    ''';

    // Mengembalikan String SVG dan total tinggi kanvas yang dihitung
    return {'svg_string': finalSvgString, 'height': y.toInt(), 'width': 384};
  }
}
