// lib/utils/laporan_exporter.dart
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class LaporanExporter {
  // =======================================================================
  // 1. CSV GENERATOR (RAW FLAT DATA)
  // =======================================================================

  static Future<File> generateCSV(
    List<Map<String, dynamic>> flatTransaksiList,
  ) async {
    final rows = <List<dynamic>>[
      [
        'Invoice',
        'Waktu Transaksi',
        'Status',
        'Catatan / Alasan Void', // 💡 Diperbarui
        'Nama Produk',
        'Tipe',
        'Qty',
        'Harga Jual',
        'HPP Satuan',
        'Subtotal Item',
        'Total HPP Item',
        'Laba Item',
      ],
    ];

    for (final item in flatTransaksiList) {
      rows.add([
        item['invoice_number'] ?? '-',
        item['waktu_transaksi'] ?? '-',
        item['status'] == 'completed' ? 'Lunas' : 'Void',
        item['catatan_struk'] ?? item['note'] ?? '-',
        item['nama_produk'] ?? '-',
        item['tipe_produk'] ?? '-',
        item['jumlah'] ?? 0,
        item['harga_jual'] ?? 0,
        item['hpp_satuan'] ?? 0,
        item['subtotal_item'] ?? 0,
        item['total_hpp_item'] ?? 0,
        item['laba_item'] ?? 0,
      ]);
    }

    final csv = const CsvEncoder().convert(rows);

    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/RawData_${DateTime.now().millisecondsSinceEpoch}.csv',
    );
    await file.writeAsString(csv);
    return file;
  }

  // =======================================================================
  // 2. EXCEL GENERATOR (MULTI-SHEET INCLUDE AUDIT & CORRECTION)
  // =======================================================================
  static Future<File> generateXLSX({
    required Map<String, dynamic> metadata,
    required Map<String, dynamic> ringkasan,
    required List<Map<String, dynamic>> transaksiList,
    required List<Map<String, dynamic>> flatTransaksiList,
    required List<Map<String, dynamic>> lossLogs,
    required List<Map<String, dynamic>> auditSessions,
    required List<Map<String, dynamic>> correctionLogs,
    required List<Map<String, dynamic>> voidLogs, // 🟢 Tambahan Parameter
  }) async {
    final excel = Excel.createExcel();

    // ---------------------------------------------
    // SHEET 1: RINGKASAN & METADATA (Tetap seperti sebelumnya)
    // ---------------------------------------------
    excel.rename('Sheet1', 'Ringkasan');
    final sheet1 = excel['Ringkasan'];
    sheet1.appendRow([TextCellValue('LAPORAN KEUANGAN KASIR')]);
    sheet1.appendRow([
      TextCellValue('Toko'),
      TextCellValue(metadata['store_name'] ?? '-'),
    ]);
    sheet1.appendRow([
      TextCellValue('Periode'),
      TextCellValue(metadata['periode'] ?? '-'),
    ]);
    sheet1.appendRow([
      TextCellValue('Status'),
      TextCellValue(metadata['status_dokumen'] ?? '-'),
    ]);
    sheet1.appendRow([
      TextCellValue('Dicetak Pada'),
      TextCellValue(metadata['waktu_cetak'] ?? '-'),
    ]);
    sheet1.appendRow([TextCellValue('')]);

    sheet1.appendRow([TextCellValue('METRIK UTAMA')]);
    sheet1.appendRow([
      TextCellValue('Total Transaksi'),
      IntCellValue((ringkasan['total_transactions'] as num?)?.toInt() ?? 0),
    ]);
    sheet1.appendRow([
      TextCellValue('Total Omzet'),
      IntCellValue((ringkasan['total_revenue'] as num?)?.toInt() ?? 0),
    ]);
    sheet1.appendRow([
      TextCellValue('Total HPP'),
      IntCellValue((ringkasan['total_hpp'] as num?)?.toInt() ?? 0),
    ]);
    sheet1.appendRow([
      TextCellValue('Laba Kotor'),
      IntCellValue((ringkasan['gross_profit'] as num?)?.toInt() ?? 0),
    ]);
    sheet1.appendRow([
      TextCellValue('Total Loss (Kerugian)'),
      IntCellValue((ringkasan['total_loss'] as num?)?.toInt() ?? 0),
    ]);
    sheet1.appendRow([
      TextCellValue('Laba Bersih Final'),
      IntCellValue((ringkasan['net_profit'] as num?)?.toInt() ?? 0),
    ]);

    // ---------------------------------------------
    // SHEET 2: DATA STRUK (INVOICE LOGS) (Tetap)
    // ---------------------------------------------
    final sheet2 = excel['Log Transaksi'];
    sheet2.appendRow([
      TextCellValue('Invoice'),
      TextCellValue('Waktu'),
      TextCellValue('Status'),
      TextCellValue('Total Omzet'),
      TextCellValue('Jml Bayar'),
      TextCellValue('Laba Kotor Struk'),
    ]);
    for (final txMap in transaksiList) {
      final tx = txMap['transaction'];
      final status = tx['status'] == 'completed' ? 'Lunas' : 'Void';
      sheet2.appendRow([
        TextCellValue(tx['invoice_number'] ?? '-'),
        TextCellValue(tx['created_at'] ?? '-'),
        TextCellValue(status),
        IntCellValue((tx['total_amount'] as num?)?.toInt() ?? 0),
        IntCellValue((tx['amount_paid'] as num?)?.toInt() ?? 0),
        IntCellValue((tx['gross_profit'] as num?)?.toInt() ?? 0),
      ]);
    }

    // ---------------------------------------------
    // SHEET 3: DATA FLAT ITEM TERJUAL (Tetap)
    // ---------------------------------------------
    final sheet3 = excel['Analisis Item Terjual'];
    sheet3.appendRow([
      TextCellValue('Invoice'),
      TextCellValue('Status'),
      TextCellValue('Produk'),
      TextCellValue('Qty'),
      TextCellValue('Harga Satuan'),
      TextCellValue('Subtotal'),
    ]);
    for (final item in flatTransaksiList) {
      sheet3.appendRow([
        TextCellValue(item['invoice_number'] ?? '-'),
        TextCellValue(item['status'] == 'completed' ? 'Lunas' : 'Void'),
        TextCellValue(item['nama_produk'] ?? '-'),
        IntCellValue((item['jumlah'] as num?)?.toInt() ?? 0),
        IntCellValue((item['harga_jual'] as num?)?.toInt() ?? 0),
        IntCellValue((item['subtotal_item'] as num?)?.toInt() ?? 0),
      ]);
    }

    // ---------------------------------------------
    // 🟢 SHEET BARU: LOG VOID TRANSAKSI
    // ---------------------------------------------
    final sheetVoid = excel['Log Void Transaksi'];
    sheetVoid.appendRow([TextCellValue('RIWAYAT PEMBATALAN TRANSAKSI (VOID)')]);
    sheetVoid.appendRow([
      TextCellValue('Waktu Void'),
      TextCellValue('Invoice'),
      TextCellValue('Nominal Transaksi'),
      TextCellValue('Alasan Pembatalan'),
    ]);

    for (final vLog in voidLogs) {
      sheetVoid.appendRow([
        TextCellValue(vLog['created_at'] ?? '-'),
        TextCellValue(vLog['invoice_number'] ?? '-'),
        IntCellValue((vLog['total_amount'] as num?)?.toInt() ?? 0),
        TextCellValue(vLog['reason'] ?? '-'),
      ]);
    }

    // ---------------------------------------------
    // SHEET 5: AUDIT & PENYESUAIAN STOK (Tetap)
    // ---------------------------------------------
    final sheet4 = excel['Penyesuaian Stok & Audit'];
    sheet4.appendRow([
      TextCellValue('LOG PENYESUAIAN STOK (SURPLUS / DEFISIT)'),
    ]);
    sheet4.appendRow([
      TextCellValue('Waktu'),
      TextCellValue('Nama Produk'),
      TextCellValue('Stok Awal'),
      TextCellValue('Stok Akhir'),
      TextCellValue('Selisih (Diff)'),
      TextCellValue('Alasan / Catatan'),
    ]);
    for (final corr in correctionLogs) {
      sheet4.appendRow([
        TextCellValue(corr['created_at'] ?? '-'),
        TextCellValue(corr['product_name'] ?? '-'),
        IntCellValue((corr['qty_before'] as num?)?.toInt() ?? 0),
        IntCellValue((corr['qty_after'] as num?)?.toInt() ?? 0),
        IntCellValue((corr['qty_diff'] as num?)?.toInt() ?? 0),
        TextCellValue(corr['reason'] ?? '-'),
      ]);
    }

    sheet4.appendRow([TextCellValue('')]);
    sheet4.appendRow([TextCellValue('RINCIAN KERUGIAN FINANSIAL (LOSS LOGS)')]);
    sheet4.appendRow([
      TextCellValue('Tanggal'),
      TextCellValue('Nama Produk'),
      TextCellValue('Jenis Loss'),
      TextCellValue('Qty Rugi'),
      TextCellValue('Modal/Unit'),
      TextCellValue('Total Loss'),
      TextCellValue('Catatan'),
    ]);
    for (final loss in lossLogs) {
      sheet4.appendRow([
        TextCellValue(loss['incident_date'] ?? '-'),
        TextCellValue(loss['product_name'] ?? '-'),
        TextCellValue(loss['loss_type'] ?? '-'),
        IntCellValue((loss['qty_lost'] as num?)?.toInt() ?? 0),
        IntCellValue((loss['modal_per_unit'] as num?)?.toInt() ?? 0),
        IntCellValue((loss['total_loss'] as num?)?.toInt() ?? 0),
        TextCellValue(loss['note'] ?? '-'),
      ]);
    }

    sheet4.appendRow([TextCellValue('')]);
    sheet4.appendRow([TextCellValue('RIWAYAT SESI AUDIT (STOCK OPNAME)')]);
    sheet4.appendRow([
      TextCellValue('Mulai Audit'),
      TextCellValue('Selesai Audit'),
      TextCellValue('Total Produk'),
      TextCellValue('Jumlah Diperiksa'),
      TextCellValue('Total Selisih'),
      TextCellValue('Total Nominal Rugi'),
    ]);
    for (final audit in auditSessions) {
      sheet4.appendRow([
        TextCellValue(audit['started_at'] ?? '-'),
        TextCellValue(audit['finished_at'] ?? '-'),
        IntCellValue((audit['total_products'] as num?)?.toInt() ?? 0),
        IntCellValue((audit['total_checked'] as num?)?.toInt() ?? 0),
        IntCellValue((audit['total_discrepancy'] as num?)?.toInt() ?? 0),
        IntCellValue((audit['total_loss_value'] as num?)?.toInt() ?? 0),
      ]);
    }

    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/Laporan_${metadata['periode'].toString().replaceAll(" ", "")}.xlsx',
    );
    await file.writeAsBytes(excel.save()!);
    return file;
  }

  // =======================================================================
  // 3. PDF GENERATOR (RICH FORMATTED DOCUMENT)
  // =======================================================================
  static Future<File> generatePDF({
    required String judul,
    required Map<String, dynamic> metadata,
    required Map<String, dynamic> ringkasan,
    required List<Map<String, dynamic>> transaksiList,
    required List<Map<String, dynamic>> lossLogs,
    required List<Map<String, dynamic>> correctionLogs,
    required List<Map<String, dynamic>> voidLogs, // 🟢 Tambahan Parameter
  }) async {
    final pdf = pw.Document();

    final totalOmzet = (ringkasan['total_revenue'] as num?)?.toDouble() ?? 0;
    final labaBersih = (ringkasan['net_profit'] as num?)?.toDouble() ?? 0;
    final labaKotor = (ringkasan['gross_profit'] as num?)?.toDouble() ?? 0;
    final totalHpp = (ringkasan['total_hpp'] as num?)?.toDouble() ?? 0;
    final totalLoss = (ringkasan['total_loss'] as num?)?.toDouble() ?? 0;
    final totalTx = (ringkasan['total_transactions'] as num?)?.toInt() ?? 0;

    String _fmt(num angka) {
      return NumberFormat.currency(
        locale: 'id_ID',
        symbol: 'Rp ',
        decimalDigits: 0,
      ).format(angka);
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          // HEADER TOKO & DOKUMEN
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    metadata['store_name'] ?? 'Toko Saya',
                    style: pw.TextStyle(
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    metadata['store_address'] ?? '-',
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.grey700,
                    ),
                  ),
                  pw.Text(
                    'Telp: ${metadata['store_phone'] ?? '-'}',
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'LAPORAN KEUANGAN',
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blue800,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Periode: ${metadata['periode']}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                  pw.Text(
                    'Dicetak: ${metadata['waktu_cetak']}',
                    style: const pw.TextStyle(
                      fontSize: 9,
                      color: PdfColors.grey600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 12),
            decoration: pw.BoxDecoration(
              color: (metadata['is_closed'] ?? false)
                  ? PdfColors.green100
                  : PdfColors.orange100,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
            ),
            child: pw.Text(
              'Status Dokumen: ${metadata['status_dokumen']}',
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: (metadata['is_closed'] ?? false)
                    ? PdfColors.green900
                    : PdfColors.orange900,
              ),
            ),
          ),
          pw.SizedBox(height: 20),
          pw.Divider(color: PdfColors.grey300),
          pw.SizedBox(height: 12),

          pw.Text(
            'RINGKASAN EKSEKUTIF',
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 10),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey300),
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                children: [
                  _cell('Total Omzet', _fmt(totalOmzet)),
                  _cell('Total HPP', _fmt(totalHpp)),
                  _cell('Laba Kotor', _fmt(labaKotor)),
                ],
              ),
              pw.TableRow(
                children: [
                  _cell('Total Transaksi', '$totalTx'),
                  _cell('Beban Rugi Audit', _fmt(totalLoss)),
                  _cell('Laba Bersih Final', _fmt(labaBersih)),
                ],
              ),
            ],
          ),

          // 🟢 TABEL LOG PEMBATALAN TRANSAKSI (VOID)
          if (voidLogs.isNotEmpty) ...[
            pw.SizedBox(height: 20),
            pw.Text(
              'LOG PEMBATALAN TRANSAKSI (VOID)',
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.red800,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.red50),
                  children: [
                    _headerCell('Waktu Void'),
                    _headerCell('Invoice'),
                    _headerCell('Total'),
                    _headerCell('Alasan Pembatalan'),
                  ],
                ),
                ...voidLogs.map((vLog) {
                  return pw.TableRow(
                    children: [
                      _dataCell(
                        vLog['created_at']?.toString().substring(0, 16) ?? '-',
                      ),
                      _dataCell(vLog['invoice_number'] ?? '-'),
                      _dataCell(
                        _fmt((vLog['total_amount'] as num?)?.toDouble() ?? 0),
                      ),
                      _dataCell(vLog['reason'] ?? '-'),
                    ],
                  );
                }),
              ],
            ),
          ],

          if (correctionLogs.isNotEmpty) ...[
            pw.SizedBox(height: 20),
            pw.Text(
              'LOG PENYESUAIAN STOK (KOREKSI FISIK)',
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blue800,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    _headerCell('Waktu'),
                    _headerCell('Nama Barang'),
                    _headerCell('Awal'),
                    _headerCell('Akhir'),
                    _headerCell('Selisih'),
                    _headerCell('Alasan'),
                  ],
                ),
                ...correctionLogs.map((corr) {
                  final diff = (corr['qty_diff'] as num?)?.toInt() ?? 0;
                  final diffText = diff > 0 ? '+$diff' : '$diff';
                  return pw.TableRow(
                    children: [
                      _dataCell(
                        corr['created_at']?.toString().substring(0, 10) ?? '-',
                      ),
                      _dataCell(corr['product_name'] ?? '-'),
                      _dataCell('${corr['qty_before']}'),
                      _dataCell('${corr['qty_after']}'),
                      _dataCell(diffText),
                      _dataCell(corr['reason'] ?? '-'),
                    ],
                  );
                }),
              ],
            ),
          ],

          if (lossLogs.isNotEmpty) ...[
            pw.SizedBox(height: 20),
            pw.Text(
              'RINCIAN KERUGIAN FINANSIAL (LOSS LOGS)',
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.red800,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    _headerCell('Tanggal'),
                    _headerCell('Nama Barang'),
                    _headerCell('Jenis Loss'),
                    _headerCell('Qty'),
                    _headerCell('Total Rugi'),
                  ],
                ),
                ...lossLogs.map((loss) {
                  final totalRugi =
                      (loss['total_loss'] as num?)?.toDouble() ?? 0;
                  return pw.TableRow(
                    children: [
                      _dataCell(
                        loss['incident_date']?.toString().substring(0, 10) ??
                            '-',
                      ),
                      _dataCell(loss['product_name'] ?? '-'),
                      _dataCell(loss['loss_type'] ?? '-'),
                      _dataCell(
                        '${loss['qty_lost'] ?? 0} ${loss['unit'] ?? ''}',
                      ),
                      _dataCell(_fmt(totalRugi)),
                    ],
                  );
                }),
              ],
            ),
          ],

          pw.SizedBox(height: 20),
          pw.Divider(color: PdfColors.grey300),
          pw.SizedBox(height: 12),
          pw.Text(
            'RINCIAN TRANSAKSI',
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 10),
          ...transaksiList.map((txData) {
            final tx = txData['transaction'];
            final items = txData['items'] as List<dynamic>;
            final isVoid = tx['status'] == 'voided';

            return pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 10),
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey300),
                color: isVoid ? PdfColors.red50 : PdfColors.white,
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        '${tx['invoice_number']} | ${tx['created_at'].toString().substring(0, 16)}',
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        isVoid
                            ? '[VOID]'
                            : 'Total: ${_fmt((tx['total_amount'] as num).toDouble())}',
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                          color: isVoid ? PdfColors.red : PdfColors.black,
                        ),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 4),
                  ...items.map((item) {
                    final qty = item['qty'];
                    final price = _fmt((item['sell_price'] as num).toDouble());
                    final sub = _fmt((item['subtotal'] as num).toDouble());
                    return pw.Padding(
                      padding: const pw.EdgeInsets.only(left: 8, bottom: 2),
                      child: pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            '- ${item['product_name']} (x$qty @ $price)',
                            style: const pw.TextStyle(
                              fontSize: 9,
                              color: PdfColors.grey800,
                            ),
                          ),
                          pw.Text(
                            sub,
                            style: const pw.TextStyle(
                              fontSize: 9,
                              color: PdfColors.grey800,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            );
          }),
        ],
      ),
    );

    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/Laporan_${metadata['periode'].toString().replaceAll(" ", "")}.pdf',
    );
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  static pw.Widget _cell(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            value,
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }

  static pw.Widget _headerCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(4),
      child: pw.Text(
        text,
        style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  static pw.Widget _dataCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(4),
      child: pw.Text(text, style: const pw.TextStyle(fontSize: 8)),
    );
  }

  // =======================================================================
  // 4. EXTERNAL LAUNCHERS
  // =======================================================================
  static Future<void> shareFile(File file) async {
    await Share.shareXFiles([XFile(file.path)], text: 'Laporan keuangan Kasir');
  }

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
