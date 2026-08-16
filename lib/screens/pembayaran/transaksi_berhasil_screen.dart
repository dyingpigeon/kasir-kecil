// import 'package:flutter/material.dart';

// import 'package:kasir_kecil/utils/struk_template.dart';
// import 'package:kasir_kecil/utils/struk_converter.dart';
// import 'package:kasir_kecil/utils/struk_pdf_helper.dart';
// import '/utils/printer_manager.dart';

// class TransaksiBerhasilScreen extends StatelessWidget {
//   final Map<String, dynamic> dataTransaksi;

//   // Constructor menerima data operan dari PembayaranScreen
//   // Struktur isi dataTransaksi diharapkan:
//   // {
//   //   'invoice': 'INV-20260614-0001',
//   //   'total_belanja': 45000.0,
//   //   'uang_diterima': 50000.0,
//   //   'kembalian': 50000.0,
//   //   'keranjang': [ ... list map item keranjang ... ]
//   // }
//   const TransaksiBerhasilScreen({super.key, required this.dataTransaksi});

//   @override
//   Widget build(BuildContext context) {
//     final colorScheme = Theme.of(context).colorScheme;
//     final listKeranjang = dataTransaksi['keranjang'] as List? ?? [];

//     return Scaffold(
//       backgroundColor: colorScheme.surfaceVariant.withOpacity(0.4),
//       body: SafeArea(
//         child: Column(
//           children: [
//             // =======================================================================
//             // 1. HEADER ANIMASI
//             // =======================================================================
//             Padding(
//               padding: const EdgeInsets.only(top: 24.0, bottom: 16.0),
//               child: Column(
//                 children: [
//                   Container(
//                     padding: const EdgeInsets.all(16),
//                     decoration: BoxDecoration(
//                       color: Colors.green.withOpacity(0.1),
//                       shape: BoxShape.circle,
//                     ),
//                     child: const Icon(
//                       Icons.check_circle,
//                       color: Colors.green,
//                       size: 64,
//                     ),
//                   ),
//                   const SizedBox(height: 12),
//                   const Text(
//                     "Transaksi Berhasil!",
//                     style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
//                   ),
//                   Text(
//                     dataTransaksi['invoice'] ?? "INV-XXXXXX",
//                     style: TextStyle(
//                       color: colorScheme.onSurfaceVariant,
//                       fontWeight: FontWeight.w500,
//                     ),
//                   ),
//                 ],
//               ),
//             ),

//             // =======================================================================
//             // 2. KERTAS SIMULASI STRUK THERMAL 58MM (SCROLLABLE)
//             // =======================================================================
//             Expanded(
//               child: Center(
//                 child: SingleChildScrollView(
//                   padding: const EdgeInsets.symmetric(horizontal: 16.0),
//                   child: Container(
//                     width: 310, // 💡 Kunci Lebar Kertas 58mm di Layar Android
//                     padding: const EdgeInsets.all(16.0),
//                     decoration: BoxDecoration(
//                       color: Colors.white, // Kertas wajib putih murni
//                       borderRadius: BorderRadius.circular(4),
//                       boxShadow: [
//                         BoxShadow(
//                           color: Colors.black.withOpacity(0.05),
//                           blurRadius: 10,
//                           offset: const Offset(0, 4),
//                         ),
//                       ],
//                     ),
//                     child: DefaultTextStyle(
//                       style: const TextStyle(
//                         color: Colors.black, // Teks wajib hitam murni
//                         fontFamily:
//                             'Courier', // Font Monospace biar spasi konsisten
//                         fontSize: 12,
//                       ),
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.stretch,
//                         mainAxisSize: MainAxisSize.min,
//                         children: [
//                           // HEAD TOKO
//                           const Center(
//                             child: Text(
//                               "KASIR KECIL STORE",
//                               style: TextStyle(
//                                 fontWeight: FontWeight.bold,
//                                 fontSize: 15,
//                               ),
//                             ),
//                           ),
//                           const Center(
//                             child: Text("Jl. Merdeka No. 45 Pontianak"),
//                           ),
//                           const Center(child: Text("Telp: 0812-3456-7890")),
//                           const Text(
//                             "================================",
//                           ), // Pas 32 Karakter
//                           // INFO TRANSAKSI
//                           Text(
//                             "Nota : ${dataTransaksi['invoice'] ?? 'INV-XXXX'}",
//                           ),
//                           Text(
//                             "Tgl  : ${DateTime.now().toString().substring(0, 16)}",
//                           ),
//                           Text("Kasir: Admin"),
//                           const Text(
//                             "--------------------------------",
//                           ), // Pas 32 Karakter
//                           // BARKODE BARANG LOOP
//                           ListView.builder(
//                             shrinkWrap: true,
//                             physics: const NeverScrollableScrollPhysics(),
//                             itemCount: listKeranjang.length,
//                             itemBuilder: (context, idx) {
//                               final item = listKeranjang[idx];
//                               final String nama =
//                                   item['product_name'] ?? 'Item';
//                               final double qty = (item['qty'] as num? ?? 1.0)
//                                   .toDouble();
//                               final double harga =
//                                   (item['sell_price'] as num? ?? 0.0)
//                                       .toDouble();
//                               final double subtotal =
//                                   (item['subtotal'] as num? ?? 0.0).toDouble();

//                               return Column(
//                                 crossAxisAlignment: CrossAxisAlignment.start,
//                                 children: [
//                                   Text(
//                                     nama,
//                                     maxLines: 1,
//                                     overflow: TextOverflow.ellipsis,
//                                   ),
//                                   Row(
//                                     mainAxisAlignment:
//                                         MainAxisAlignment.spaceBetween,
//                                     children: [
//                                       Text(
//                                         "  ${qty.toStringAsFixed(0)} x Rp ${harga.toStringAsFixed(0)}",
//                                       ),
//                                       Text("Rp ${subtotal.toStringAsFixed(0)}"),
//                                     ],
//                                   ),
//                                   const SizedBox(height: 4),
//                                 ],
//                               );
//                             },
//                           ),
//                           const Text("--------------------------------"),

//                           // RINGKASAN MATEMATIKA KASIR
//                           _buildRowStruk(
//                             "TOTAL",
//                             (dataTransaksi['total_belanja'] as num? ?? 0)
//                                 .toDouble(),
//                           ),
//                           _buildRowStruk(
//                             "BAYAR",
//                             (dataTransaksi['uang_diterima'] as num? ?? 0)
//                                 .toDouble(),
//                           ),
//                           _buildRowStruk(
//                             "KEMBALI",
//                             (dataTransaksi['kembalian'] as num? ?? 0)
//                                 .toDouble(),
//                           ),
//                           const Text("================================"),
//                           const SizedBox(height: 8),

//                           // FOOTER STRUK
//                           const Center(child: Text("TERIMA KASIH")),
//                           const Center(child: Text("BARANG YANG SUDAH DIBELI")),
//                           const Center(
//                             child: Text("TIDAK DAPAT DITUKAR KEMBALI"),
//                           ),
//                           const SizedBox(height: 8),
//                         ],
//                       ),
//                     ),
//                   ),
//                 ),
//               ),
//             ),

//             // =======================================================================
//             // 3. SEKSI ACTION BUTTONS (PRINT, SHARE, DONE)
//             // =======================================================================
//             Container(
//               padding: const EdgeInsets.all(16.0),
//               color: colorScheme.surface,
//               child: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   Row(
//                     children: [
//                       // 🔴 TOMBOL PRINT BT - VERSI PRODUKSI TERINTEGRASI
//                       Expanded(
//                         child: OutlinedButton.icon(
//                           onPressed: () async {
//                             // 1. Beri notifikasi visual awal ke kasir
//                             ScaffoldMessenger.of(context).showSnackBar(
//                               const SnackBar(
//                                 content: Text("Memproses gambar struk..."),
//                                 duration: Duration(milliseconds: 800),
//                               ),
//                             );

//                             try {
//                               // 2. Validasi koneksi printer secara real-time
//                               if (!PrinterManager.isConnected) {
//                                 ScaffoldMessenger.of(context).showSnackBar(
//                                   const SnackBar(
//                                     content: Text(
//                                       "Printer terputus. Mencoba menghubungkan kembali...",
//                                     ),
//                                   ),
//                                 );

//                                 // Memicu pencarian otomatis printer default (Pola nama RPP02N dkk)
//                                 // Catatan: Jika ingin menggunakan sistem Bottom Sheet, kamu bisa arahkan user ke PrinterScreen,
//                                 // tetapi di sini kita lakukan reconnection otomatis demi kecepatan kasir.
//                                 bool terhubungKembali =
//                                     await PrinterManager.hubungkanPrinter();
//                                 if (!terhubungKembali) {
//                                   if (context.mounted) {
//                                     ScaffoldMessenger.of(context).showSnackBar(
//                                       const SnackBar(
//                                         content: Text(
//                                           "❌ Gagal menyambungkan printer. Pastikan printer menyala!",
//                                         ),
//                                         backgroundColor: Colors.red,
//                                       ),
//                                     );
//                                   }
//                                   return; // Hentikan proses jika printer benar-benar mati
//                                 }
//                               }

//                               // 3. Jahit dataTransaksi menjadi teks XML SVG via StrukTemplate
//                               final hasilRakit = StrukTemplate.rakitStrukSvg(
//                                 dataTransaksi,
//                               );
//                               final String svgString = hasilRakit['svg_string'];
//                               final int tinggiKertas = hasilRakit['height'];

//                               // 4. Ubah teks SVG tersebut menjadi Biner Gambar Hitam Putih via StrukConverter
//                               final imageBytes =
//                                   await StrukConverter.konversiSvgKeByte(
//                                     svgString,
//                                     384, // Lebar fixed printer thermal 58mm
//                                     tinggiKertas,
//                                   );

//                               if (imageBytes != null && context.mounted) {
//                                 // 5. TEMBAK DATA BINER GAMBAR LANGSUNG KE PRINTER BLUETOOTH AKTIF
//                                 bool suksesCetak =
//                                     await PrinterManager.cetakGambarStruk(
//                                       imageBytes,
//                                     );

//                                 if (context.mounted) {
//                                   if (suksesCetak) {
//                                     ScaffoldMessenger.of(context).showSnackBar(
//                                       const SnackBar(
//                                         content: Text(
//                                           "🖨️ Struk berhasil dicetak!",
//                                         ),
//                                         backgroundColor: Colors.green,
//                                       ),
//                                     );
//                                   } else {
//                                     ScaffoldMessenger.of(context).showSnackBar(
//                                       const SnackBar(
//                                         content: Text(
//                                           "❌ Gagal mengirim data cetak ke hardware.",
//                                         ),
//                                         backgroundColor: Colors.red,
//                                       ),
//                                     );
//                                   }
//                                 }
//                               }
//                             } catch (e) {
//                               if (context.mounted) {
//                                 ScaffoldMessenger.of(context).showSnackBar(
//                                   SnackBar(
//                                     content: Text("Gagal memproses struk: $e"),
//                                     backgroundColor: Colors.red,
//                                   ),
//                                 );
//                               }
//                             }
//                           },
//                           icon: const Icon(Icons.print_outlined),
//                           label: const Text("Print Struk"),
//                           style: OutlinedButton.styleFrom(
//                             padding: const EdgeInsets.symmetric(vertical: 12),
//                             shape: RoundedRectangleBorder(
//                               borderRadius: BorderRadius.circular(8),
//                             ),
//                           ),
//                         ),
//                       ),
//                       const SizedBox(width: 12),

//                       // TOMBOL SHARE PDF
//                       // Di dalam TransaksiBerhasilScreen, bagian tombol Share PDF:
//                       // TOMBOL SHARE PDF
//                       Expanded(
//                         child: OutlinedButton.icon(
//                           onPressed: () async {
//                             ScaffoldMessenger.of(context).showSnackBar(
//                               const SnackBar(
//                                 content: Text("Menyiapkan dokumen PDF..."),
//                               ),
//                             );

//                             try {
//                               // 1. Rakit data transaksi menjadi teks XML SVG
//                               final hasilRakit = StrukTemplate.rakitStrukSvg(
//                                 dataTransaksi,
//                               );
//                               final String svgString = hasilRakit['svg_string'];
//                               final int tinggiKertas = hasilRakit['height'];

//                               // 2. Ubah teks SVG menjadi gambar hitam-putih
//                               final imageBytes =
//                                   await StrukConverter.konversiSvgKeByte(
//                                     svgString,
//                                     384,
//                                     tinggiKertas,
//                                   );

//                               if (imageBytes != null && context.mounted) {
//                                 // 3. 💡 PANGGIL HELPER PDF DI SINI
//                                 final invoiceNumber =
//                                     dataTransaksi['invoice'] ?? 'Baru';

//                                 await StrukPdfHelper.buatDanSharePdf(
//                                   imageBytes,
//                                   384,
//                                   tinggiKertas,
//                                   invoiceNumber,
//                                 );
//                               }
//                             } catch (e) {
//                               if (context.mounted) {
//                                 ScaffoldMessenger.of(context).showSnackBar(
//                                   SnackBar(
//                                     content: Text("Gagal membagikan struk: $e"),
//                                     backgroundColor: Colors.red,
//                                   ),
//                                 );
//                               }
//                             }
//                           },
//                           icon: const Icon(Icons.share_outlined),
//                           label: const Text("Share PDF"),
//                           style: OutlinedButton.styleFrom(
//                             padding: const EdgeInsets.symmetric(vertical: 12),
//                             shape: RoundedRectangleBorder(
//                               borderRadius: BorderRadius.circular(8),
//                             ),
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 12),

//                   // TOMBOL DONE (KEMBALI KE KASIR UTAMA - RE-FRESH)
//                   ElevatedButton(
//                     onPressed: () {
//                       // Hapus seluruh tumpukan halaman lama, kembali bersih ke layar awal kasir
//                       Navigator.of(context).popUntil((route) => route.isFirst);
//                     },
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: colorScheme.primary,
//                       foregroundColor: colorScheme.onPrimary,
//                       minimumSize: const Size.fromHeight(48),
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(8),
//                       ),
//                     ),
//                     child: const Text(
//                       "Selesai (Transaksi Baru)",
//                       style: TextStyle(fontWeight: FontWeight.bold),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   // Helper row struk thermal pas 32 karakter
//   Widget _buildRowStruk(String label, double nilai) {
//     return Row(
//       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//       children: [
//         Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
//         Text("Rp ${nilai.toStringAsFixed(0)}"),
//       ],
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:kasir_kecil/utils/struk_template.dart';
import 'package:kasir_kecil/utils/struk_converter.dart';
import 'package:kasir_kecil/utils/struk_pdf_helper.dart';
import '/utils/printer_manager.dart';

class TransaksiBerhasilScreen extends StatefulWidget {
  final Map<String, dynamic> dataTransaksi;

  // Constructor menerima data operan dari PembayaranScreen
  const TransaksiBerhasilScreen({super.key, required this.dataTransaksi});

  @override
  State<TransaksiBerhasilScreen> createState() =>
      _TransaksiBerhasilScreenState();
}

class _TransaksiBerhasilScreenState extends State<TransaksiBerhasilScreen> {
  final FocusNode _keyboardFocusNode = FocusNode();
  @override
  void initState() {
    super.initState();

    // 💡 EKSEKUSI CETAK OTOMATIS JIKA DICENTANG DI DIALOG SEBELUMNYA
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final bool isCetakOtomatis =
          widget.dataTransaksi['is_cetak_struk'] == true;
      if (isCetakOtomatis) {
        _prosesCetakStruk();
      }
    });
  }

  @override
  void dispose() {
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  void _handleKeyboard(KeyEvent event) {
    if (event is KeyDownEvent &&
        (event.logicalKey == LogicalKeyboardKey.enter ||
            event.logicalKey == LogicalKeyboardKey.numpadEnter)) {
      _selesaiTransaksi();
    }
  }

  void _selesaiTransaksi() {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  // 💡 FUNGSI CETAK STRUK DIEKSTRAK AGAR BISA DIPANGGIL OTOMATIS & MANUAL
  Future<void> _prosesCetakStruk() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Memproses gambar struk..."),
        duration: Duration(milliseconds: 800),
      ),
    );

    try {
      // 1. Validasi koneksi printer secara real-time
      if (!PrinterManager.isConnected) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Printer terputus. Mencoba menghubungkan kembali..."),
          ),
        );

        bool terhubungKembali = await PrinterManager.hubungkanPrinter();
        if (!terhubungKembali) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  "❌ Gagal menyambungkan printer. Pastikan printer menyala!",
                ),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }
      }

      // 2. Jahit dataTransaksi menjadi teks XML SVG
      final hasilRakit = StrukTemplate.rakitStrukSvg(widget.dataTransaksi);
      final String svgString = hasilRakit['svg_string'];
      final int tinggiKertas = hasilRakit['height'];

      // 3. Ubah teks SVG tersebut menjadi Biner Gambar Hitam Putih
      final imageBytes = await StrukConverter.konversiSvgKeByte(
        svgString,
        384, // Lebar fixed printer thermal 58mm
        tinggiKertas,
      );

      if (imageBytes != null && mounted) {
        // 4. Tembak data biner gambar ke printer bluetooth aktif
        bool suksesCetak = await PrinterManager.cetakGambarStruk(imageBytes);

        if (mounted) {
          if (suksesCetak) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text("🖨️ Struk berhasil dicetak!"),
                backgroundColor: Colors.green,
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text("❌ Gagal mengirim data cetak ke hardware."),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Gagal memproses struk: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final listKeranjang = widget.dataTransaksi['keranjang'] as List? ?? [];

    return KeyboardListener(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: _handleKeyboard,
      child: Scaffold(
        backgroundColor: colorScheme.surfaceVariant.withOpacity(0.4),
        body: SafeArea(
          child: Column(
            children: [
              // =======================================================================
              // 1. HEADER ANIMASI
              // =======================================================================
              Padding(
                padding: const EdgeInsets.only(top: 24.0, bottom: 16.0),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_circle,
                        color: Colors.green,
                        size: 64,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      "Transaksi Berhasil!",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      widget.dataTransaksi['invoice'] ?? "INV-XXXXXX",
                      style: TextStyle(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              // =======================================================================
              // 2. KERTAS SIMULASI STRUK THERMAL 58MM
              // =======================================================================
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Container(
                      width: 310,
                      padding: const EdgeInsets.all(16.0),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: DefaultTextStyle(
                        style: const TextStyle(
                          color: Colors.black,
                          fontFamily: 'Courier',
                          fontSize: 12,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Center(
                              child: Text(
                                "KASIR KECIL STORE",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            const Center(
                              child: Text("Jl. Merdeka No. 45 Pontianak"),
                            ),
                            const Center(child: Text("Telp: 0812-3456-7890")),
                            const Text("================================"),
                            Text(
                              "Nota : ${widget.dataTransaksi['invoice'] ?? 'INV-XXXX'}",
                            ),
                            Text(
                              "Tgl  : ${DateTime.now().toString().substring(0, 16)}",
                            ),
                            const Text("Kasir: Admin"),
                            const Text("--------------------------------"),
                            ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: listKeranjang.length,
                              itemBuilder: (context, idx) {
                                final item = listKeranjang[idx];
                                final String nama =
                                    item['product_name'] ?? 'Item';
                                final double qty = (item['qty'] as num? ?? 1.0)
                                    .toDouble();
                                final double harga =
                                    (item['sell_price'] as num? ?? 0.0)
                                        .toDouble();
                                final double subtotal =
                                    (item['subtotal'] as num? ?? 0.0)
                                        .toDouble();

                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      nama,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          "  ${qty.toStringAsFixed(0)} x Rp ${harga.toStringAsFixed(0)}",
                                        ),
                                        Text(
                                          "Rp ${subtotal.toStringAsFixed(0)}",
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                  ],
                                );
                              },
                            ),
                            const Text("--------------------------------"),
                            _buildRowStruk(
                              "TOTAL",
                              (widget.dataTransaksi['total_belanja'] as num? ??
                                      0)
                                  .toDouble(),
                            ),
                            _buildRowStruk(
                              "BAYAR",
                              (widget.dataTransaksi['uang_diterima'] as num? ??
                                      0)
                                  .toDouble(),
                            ),
                            _buildRowStruk(
                              "KEMBALI",
                              (widget.dataTransaksi['kembalian'] as num? ?? 0)
                                  .toDouble(),
                            ),
                            const Text("================================"),
                            const SizedBox(height: 8),
                            const Center(child: Text("TERIMA KASIH")),
                            const Center(
                              child: Text("BARANG YANG SUDAH DIBELI"),
                            ),
                            const Center(
                              child: Text("TIDAK DAPAT DITUKAR KEMBALI"),
                            ),
                            const SizedBox(height: 8),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // =======================================================================
              // 3. SEKSI ACTION BUTTONS
              // =======================================================================
              Container(
                padding: const EdgeInsets.all(16.0),
                color: colorScheme.surface,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        // 💡 TOMBOL PRINT SEKARANG HANYA MEMANGGIL FUNGSI _prosesCetakStruk
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _prosesCetakStruk,
                            icon: const Icon(Icons.print_outlined),
                            label: const Text("Print Struk"),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),

                        // TOMBOL SHARE PDF
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text("Menyiapkan dokumen PDF..."),
                                ),
                              );

                              try {
                                final hasilRakit = StrukTemplate.rakitStrukSvg(
                                  widget.dataTransaksi,
                                );
                                final String svgString =
                                    hasilRakit['svg_string'];
                                final int tinggiKertas = hasilRakit['height'];

                                final imageBytes =
                                    await StrukConverter.konversiSvgKeByte(
                                      svgString,
                                      384,
                                      tinggiKertas,
                                    );

                                if (imageBytes != null && mounted) {
                                  final invoiceNumber =
                                      widget.dataTransaksi['invoice'] ?? 'Baru';
                                  await StrukPdfHelper.buatDanSharePdf(
                                    imageBytes,
                                    384,
                                    tinggiKertas,
                                    invoiceNumber,
                                  );
                                }
                              } catch (e) {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        "Gagal membagikan struk: $e",
                                      ),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              }
                            },
                            icon: const Icon(Icons.share_outlined),
                            label: const Text("Share PDF"),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // TOMBOL DONE
                    ElevatedButton(
                      onPressed: _selesaiTransaksi,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        foregroundColor: colorScheme.onPrimary,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        "Selesai (Transaksi Baru)",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRowStruk(String label, double nilai) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        Text("Rp ${nilai.toStringAsFixed(0)}"),
      ],
    );
  }
}
