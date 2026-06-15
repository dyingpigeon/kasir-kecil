// Lokasi file: lib/utils/struk_pdf_helper.dart

import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class StrukPdfHelper {
  /// Membungkus gambar biner struk menjadi dokumen PDF lalu memicu menu Share HP
  static Future<void> buatDanSharePdf(
    Uint8List imageBytes,
    int rawWidth,
    int rawHeight,
    String invoiceName,
  ) async {
    // 1. Buat dokumen PDF kosong
    final pdf = pw.Document();

    // 2. Siapkan gambar dari memori
    final image = pw.MemoryImage(imageBytes);

    // 3. Kalkulasi ukuran kertas PDF
    // Kertas 58mm lebarnya sekitar 164.4 points di PDF.
    // Tingginya kita hitung secara proporsional dari gambar asli SVG agar tidak lonjong/gepeng.
    const double pdfWidth = 58 * PdfPageFormat.mm;
    final double pdfHeight = (rawHeight / rawWidth) * pdfWidth;

    // 4. Tambahkan satu halaman dengan ukuran kustom tersebut
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(pdfWidth, pdfHeight, marginAll: 0),
        build: (pw.Context context) {
          // Isi halamannya murni hanya gambar struk kita secara penuh
          return pw.Center(child: pw.Image(image, fit: pw.BoxFit.fill));
        },
      ),
    );

    // 5. Render dokumen menjadi biner PDF
    final Uint8List pdfBytes = await pdf.save();

    // 6. Panggil fungsi sakti dari package 'printing' untuk membagikan file
    await Printing.sharePdf(
      bytes: pdfBytes,
      filename: 'Struk_$invoiceName.pdf', // Nama file saat disimpan
    );
  }
}
