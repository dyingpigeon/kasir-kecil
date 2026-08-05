// lib/utils/laporan_exporter.dart
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class LaporanExporter {
  /// Menghasilkan CSV dari data transaksi
  static Future<File> generateCSV(
    List<Map<String, dynamic>> transaksiList,
  ) async {
    final rows = <List<dynamic>>[
      [
        'Invoice',
        'Tanggal',
        'Metode',
        'Status',
        'Total',
        'Diskon',
        'Laba Kotor',
        'Jumlah Item',
      ],
    ];

    for (final tx in transaksiList) {
      final items = (tx['items'] as List<dynamic>?)?.length ?? 0;
      final status = tx['status'] == 'completed' ? 'Lunas' : 'Void';
      rows.add([
        tx['invoice_number'] ?? '-',
        tx['created_at']?.substring(0, 10) ?? '-',
        tx['payment_method'] ?? '-',
        status,
        (tx['total_amount'] as num?)?.toInt() ?? 0,
        (tx['discount_amount'] as num?)?.toInt() ?? 0,
        (tx['gross_profit'] as num?)?.toInt() ?? 0,
        items,
      ]);
    }

    // FIX 1: Gunakan CsvToListConverter yang benar dari package csv
    // FIX 1: Gunakan encoder.convert() atau ListToCsvConverter dari package csv
    final csv = const CsvEncoder().convert(rows);
    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/laporan_${DateTime.now().millisecondsSinceEpoch}.csv',
    );
    await file.writeAsString(csv);
    return file;
  }

  /// Menghasilkan XLSX dari data transaksi
  static Future<File> generateXLSX(
    List<Map<String, dynamic>> transaksiList,
  ) async {
    final excel = Excel.createExcel();
    final sheet = excel['Laporan'];

    // FIX 2: Gunakan CellValue yang benar untuk package excel terbaru
    final headers = [
      'Invoice',
      'Tanggal',
      'Metode',
      'Status',
      'Total',
      'Diskon',
      'Laba Kotor',
      'Jumlah Item',
    ];

    sheet.appendRow(headers.map((h) => TextCellValue(h)).toList());

    for (final tx in transaksiList) {
      final items = (tx['items'] as List<dynamic>?)?.length ?? 0;
      final status = tx['status'] == 'completed' ? 'Lunas' : 'Void';
      sheet.appendRow([
        TextCellValue(tx['invoice_number'] ?? '-'),
        TextCellValue(tx['created_at']?.substring(0, 10) ?? '-'),
        TextCellValue(tx['payment_method'] ?? '-'),
        TextCellValue(status),
        IntCellValue((tx['total_amount'] as num?)?.toInt() ?? 0),
        IntCellValue((tx['discount_amount'] as num?)?.toInt() ?? 0),
        IntCellValue((tx['gross_profit'] as num?)?.toInt() ?? 0),
        IntCellValue(items),
      ]);
    }

    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/laporan_${DateTime.now().millisecondsSinceEpoch}.xlsx',
    );
    await file.writeAsBytes(excel.save()!);
    return file;
  }

  /// Menghasilkan PDF dari data transaksi
  static Future<File> generatePDF({
    required String judul,
    required Map<String, dynamic> ringkasan,
    required List<Map<String, dynamic>> transaksiList,
  }) async {
    final pdf = pw.Document();
    final totalOmzet = (ringkasan['total_revenue'] as num?)?.toDouble() ?? 0;
    final labaBersih = (ringkasan['net_profit'] as num?)?.toDouble() ?? 0;
    final labaKotor = (ringkasan['gross_profit'] as num?)?.toDouble() ?? 0;
    final totalHpp = (ringkasan['total_hpp'] as num?)?.toDouble() ?? 0;
    final totalLoss = (ringkasan['total_loss'] as num?)?.toDouble() ?? 0;
    final totalTx = (ringkasan['total_transactions'] as num?)?.toInt() ?? 0;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(20),
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              judul,
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Table(
            children: [
              pw.TableRow(
                children: [
                  _cell('Omzet', 'Rp ${totalOmzet.toStringAsFixed(0)}'),
                  _cell('Laba Kotor', 'Rp ${labaKotor.toStringAsFixed(0)}'),
                  _cell('Laba Bersih', 'Rp ${labaBersih.toStringAsFixed(0)}'),
                ],
              ),
              pw.TableRow(
                children: [
                  _cell('HPP', 'Rp ${totalHpp.toStringAsFixed(0)}'),
                  _cell('Beban Rugi', 'Rp ${totalLoss.toStringAsFixed(0)}'),
                  _cell('Transaksi', '$totalTx'),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 24),
          pw.Text(
            'Detail Transaksi',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14),
          ),
          pw.SizedBox(height: 8),
          pw.Table(
            border: pw.TableBorder.all(),
            children: [
              pw.TableRow(
                children: [
                  _headerCell('Invoice'),
                  _headerCell('Tanggal'),
                  _headerCell('Total'),
                  _headerCell('Status'),
                ],
              ),
              ...transaksiList.map((tx) {
                final status = tx['status'] == 'completed' ? 'Lunas' : 'Void';
                // FIX 3: Hapus null-aware operator yang tidak valid
                final total = ((tx['total_amount'] as num?)?.toDouble() ?? 0)
                    .toStringAsFixed(0);
                return pw.TableRow(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(
                        tx['invoice_number'] ?? '-',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(
                        tx['created_at']?.substring(0, 10) ?? '-',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(
                        'Rp $total',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(
                        status,
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ),
                  ],
                );
              }),
            ],
          ),
        ],
      ),
    );

    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/laporan_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  static pw.Widget _cell(String label, String value) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(label, style: const pw.TextStyle(fontSize: 10)),
        pw.SizedBox(height: 4),
        pw.Text(
          value,
          style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 8),
      ],
    );
  }

  static pw.Widget _headerCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(4),
      child: pw.Text(
        text,
        style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  /// Share file ke aplikasi lain
  static Future<void> shareFile(File file) async {
    await Share.shareXFiles([
      XFile(file.path),
    ], text: 'Laporan keuangan Kasir Kecil');
  }

  /// Kirim laporan via WhatsApp (deep link)
  static Future<void> shareViaWhatsApp(String pesan) async {
    final encoded = Uri.encodeComponent(pesan);
    final url = 'https://wa.me/?text=$encoded';
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      throw Exception('Tidak dapat membuka WhatsApp');
    }
  }
}
