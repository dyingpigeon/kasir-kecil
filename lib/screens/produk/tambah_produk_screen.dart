// import 'package:flutter/material.dart';
// import 'package:kasir_kecil/screens/produk/tambah_jasa_screen.dart';

// class TambahProdukScreen extends StatelessWidget {
//   const TambahProdukScreen({super.key});

//   @override
//   Widget build(BuildContext context) {
//     // 💡 Mengambil ColorScheme dari tema global aplikasi
//     final colorScheme = Theme.of(context).colorScheme;

//     // Pemetaan warna background dan card menggunakan semantic colors
//     final backgroundColor = colorScheme.surface;
//     final cardColor = colorScheme.surfaceContainerHighest; // atau surfaceVariant

//     return Scaffold(
//       backgroundColor: backgroundColor,
//       appBar: AppBar(
//         backgroundColor: backgroundColor,
//         elevation: 0,
//         leading: IconButton(
//           icon: Icon(Icons.arrow_back_ios_new, size: 18, color: colorScheme.onSurface),
//           onPressed: () => Navigator.pop(context),
//         ),
//         title: Text(
//           "Tambah Produk",
//           style: TextStyle(
//             fontSize: 18,
//             fontWeight: FontWeight.bold,
//             color: colorScheme.onSurface,
//           ),
//         ),
//         centerTitle: true,
//       ),
//       body: Padding(
//         padding: const EdgeInsets.all(16.0),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.stretch,
//           children: [
//             Text(
//               "Pilih cara menambahkan produk baru:",
//               style: TextStyle(
//                 color: colorScheme.onSurfaceVariant, // Pengganti Colors.grey
//                 fontSize: 15,
//                 fontWeight: FontWeight.w500,
//               ),
//             ),
//             const SizedBox(height: 16),

//             // 1. MENU OPSI: PILIH DARI DATABASE FMCG
//             _buildMenuCard(
//               context: context,
//               cardColor: cardColor,
//               colorScheme: colorScheme,
//               icon: Icons.add_box,
//               iconColor: colorScheme.primary, // Memakai warna utama aplikasi
//               iconBgColor: colorScheme.primaryContainer, // Warna background container menyesuaikan primary
//               title: "Pilih dari database FMCG",
//               subtitle: "Cari dari ribuan produk yang sudah tersedia",
//               onTap: () {
//                 // TODO: Navigasi ke halaman pencarian database FMCG kamu
//               },
//             ),
//             const SizedBox(height: 12),

//             // 2. MENU OPSI: SCAN BARCODE PRODUK
//             _buildMenuCard(
//               context: context,
//               cardColor: cardColor,
//               colorScheme: colorScheme,
//               icon: Icons.qr_code_scanner,
//               iconColor: colorScheme.tertiary, // Menggunakan warna tersier/aksen (biasanya biru/ungu di Material 3)
//               iconBgColor: colorScheme.tertiaryContainer,
//               title: "Scan barcode produk",
//               subtitle: "Arahkan kamera ke barcode barang",
//               onTap: () {
//                 // TODO: Panggil fungsi kamera / scanner barcode
//               },
//             ),
//             const SizedBox(height: 24),

//             // 3. TOMBOL BAWAH: TAMBAH LAYANAN JASA (OUTLINED STYLE)
//             OutlinedButton.icon(
//               onPressed: () {
//                 Navigator.push(
//                   context,
//                   MaterialPageRoute(builder: (context) => const TambahJasaScreen()),
//                 );
//               },
//               style: OutlinedButton.styleFrom(
//                 padding: const EdgeInsets.symmetric(vertical: 16),
//                 side: BorderSide(color: colorScheme.outlineVariant, width: 1), // Pengganti white24
//                 shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//               ),
//               icon: Icon(Icons.add, size: 20, color: colorScheme.onSurface),
//               label: Text(
//                 "Tambah layanan jasa",
//                 style: TextStyle(
//                   color: colorScheme.onSurface, // Pengganti Colors.white
//                   fontSize: 15,
//                   fontWeight: FontWeight.bold,
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   // REUSABLE WIDGET: UNTUK KARTU PILIHAN CARA TAMBAH BARANG
//   Widget _buildMenuCard({
//     required BuildContext context,
//     required Color cardColor,
//     required ColorScheme colorScheme, // 💡 Tambahkan parameter colorScheme
//     required IconData icon,
//     required Color iconColor,
//     required Color iconBgColor,
//     required String title,
//     required String subtitle,
//     required VoidCallback onTap,
//   }) {
//     return InkWell(
//       onTap: onTap,
//       borderRadius: BorderRadius.circular(16),
//       child: Container(
//         padding: const EdgeInsets.all(16),
//         decoration: BoxDecoration(
//           color: cardColor,
//           borderRadius: BorderRadius.circular(16),
//           border: Border.all(color: colorScheme.outlineVariant), // Pengganti white10
//         ),
//         child: Row(
//           children: [
//             // Kontainer Ikon Visual Kiri
//             Container(
//               width: 52,
//               height: 52,
//               decoration: BoxDecoration(
//                 color: iconBgColor.withOpacity(0.4),
//                 borderRadius: BorderRadius.circular(12),
//               ),
//               child: Icon(icon, color: iconColor, size: 26),
//             ),
//             const SizedBox(width: 16),

//             // Deskripsi Menu (Tengah)
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     title,
//                     style: TextStyle(
//                       fontSize: 16,
//                       fontWeight: FontWeight.bold,
//                       color: colorScheme.onSurface, // Pengganti Colors.white
//                     ),
//                   ),
//                   const SizedBox(height: 4),
//                   Text(
//                     subtitle,
//                     style: TextStyle(
//                       fontSize: 12,
//                       color: colorScheme.onSurfaceVariant, // Pengganti Colors.grey
//                     ),
//                   ),
//                 ],
//               ),
//             ),

//             // Petunjuk Aksi Klik (Chevron Kanan)
//             Icon(
//               Icons.chevron_right,
//               color: colorScheme.onSurfaceVariant.withOpacity(0.5), // Pengganti white.withOpacity(0.3)
//               size: 18,
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:kasir_kecil/controllers/produk_controller.dart';
import 'package:kasir_kecil/screens/produk/tambah_batch_screen.dart';
import 'package:kasir_kecil/screens/produk/tambah_jasa_screen.dart';

class TambahProdukScreen extends StatefulWidget {
  const TambahProdukScreen({super.key});

  @override
  State<TambahProdukScreen> createState() => _TambahProdukScreenState();
}

class _TambahProdukScreenState extends State<TambahProdukScreen> {
  late final ProdukController _controller;
  final _formKey = GlobalKey<FormState>();

  // ── Form Controllers ──
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _hargaJualController = TextEditingController();
  final TextEditingController _barcodeController = TextEditingController();
  final TextEditingController _jumlahStokController = TextEditingController();
  final TextEditingController _hargaModalController = TextEditingController();

  // ── Form State Internal ──
  int? _selectedCategoryId;
  String _selectedSatuan = 'pcs';
  final List<String> _satuanList = ['pcs', 'kg', 'liter', 'box', 'pack'];

  // ── State Autocomplete FMCG ──
  bool _showSuggestions = false;
  List<Map<String, dynamic>> _suggestions = [];
  Map<String, dynamic>?
  _selectedFmcgProduct; // Jika tidak null, field Nama & Barcode terkunci

  @override
  void initState() {
    super.initState();

    _controller = context.read<ProdukController>();
    // Pastikan data FMCG sudah dimuat dari SQLite
    if (_controller.fmcgList.isEmpty) {
      _controller.loadFmcgDatabase();
    }

    if (_controller.kategoriList.isEmpty) {
      _controller.loadDataInit();
    }

    // Listener untuk Autocomplete Search
    _namaController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _namaController.removeListener(_onSearchChanged);
    _namaController.dispose();
    _hargaJualController.dispose();
    _barcodeController.dispose();
    _jumlahStokController.dispose();
    _hargaModalController.dispose();
    super.dispose();
  }

  // =======================================================================
  // LOGIKA UX: AUTOCOMPLETE & FMCG
  // =======================================================================

  void _onSearchChanged() {
    final keyword = _namaController.text.trim().toLowerCase();

    // Jika user sedang edit/hapus setelah memilih FMCG, buka kunci form
    if (_selectedFmcgProduct != null &&
        keyword != _selectedFmcgProduct!['name'].toString().toLowerCase()) {
      setState(() {
        _selectedFmcgProduct = null;
        _barcodeController.clear();
      });
    }

    if (keyword.isEmpty) {
      setState(() {
        _showSuggestions = false;
        _suggestions = [];
      });
      return;
    }

    // Hindari trigger pencarian jika text sama dengan FMCG yang sudah dipilih
    if (_selectedFmcgProduct != null &&
        keyword == _selectedFmcgProduct!['name'].toString().toLowerCase()) {
      return;
    }

    // Filter daftar FMCG dari Controller
    final list = _controller.fmcgList.where((p) {
      final name = (p['name'] ?? '').toString().toLowerCase();
      final barcode = (p['barcode'] ?? '').toString().toLowerCase();
      return name.contains(keyword) || barcode.contains(keyword);
    }).toList();

    setState(() {
      _suggestions = list.take(5).toList(); // Ambil 5 teratas
      _showSuggestions = true;
    });
  }

  void _pilihProdukFmcg(Map<String, dynamic> fmcg) {
    // 1. Matikan dropdown & keyboard
    setState(() {
      _showSuggestions = false;
      FocusScope.of(context).unfocus();
    });

    // 2. LOGIKA DEBUG: Cek apakah flag duplikat terdeteksi
    debugPrint(
      "DEBUG: FMCG Data: $fmcg",
    ); // Cek di console log apakah is_already_exist benar-benar ada dan nilainya 1

    // 3. Jika produk sudah ada di katalog toko, munculkan dialog
    if (fmcg['is_already_exist'] == 1 || fmcg['is_already_exist'] == true) {
      debugPrint("DEBUG: Duplikat terdeteksi, memunculkan dialog...");
      _showDuplicateDialog(
        productName: fmcg['existing_product_name'] ?? fmcg['name'] ?? 'Produk',
        productId: fmcg['existing_product_id'] ?? 0,
      );
      return;
    }

    // 4. Jika produk baru, baru lakukan pengisian field
    setState(() {
      _selectedFmcgProduct = fmcg;
      _namaController.text = fmcg['name'] ?? '';
      _barcodeController.text = fmcg['barcode']?.toString() ?? '';
      // ... (lanjutkan set kategori/satuan)
    });
  }

  void _simulasikanScanBarcode() {
    // TODO: Ganti dengan pemanggilan library scanner sungguhan
    // Contoh mock: User scan barcode Indomie
    _namaController.text =
        "8999999045055"; // Ini akan men-trigger _onSearchChanged
  }

  // =======================================================================
  // LOGIKA UX: SIMPAN & DIALOG
  // =======================================================================

  void _prosesSimpanProduk() async {
    if (!_formKey.currentState!.validate()) return;

    final barcode = _barcodeController.text.trim();

    debugPrint("DEBUG: Menjalankan _prosesSimpanProduk");
    debugPrint(
      "DEBUG: _selectedFmcgProduct is null: ${_selectedFmcgProduct == null}",
    );
    debugPrint("DEBUG: Barcode yang akan dicek: '$barcode'");

    // 💡 SEKARANG: Mau manual atau quick-fill, jika barcodenya ada isinya, WAJIB CEK KE TOKO
    if (barcode.isNotEmpty) {
      final checkResult = await _controller.checkDuplicateBarcode(barcode);
      final status = checkResult['status'];

      debugPrint("DEBUG: Hasil checkDuplicateBarcode -> Status: $status");

      // Jika status menyatakan produk sudah ada di katalog tokomu
      if (status == 'exist_restock' || status == 'exist_alias_restock') {
        final existingProduct = checkResult['product'];
        debugPrint(
          "DEBUG: Duplikat ditemukan! Memunculkan dialog restock untuk ID: ${existingProduct['id']}",
        );

        _showDuplicateDialog(
          productName: existingProduct['name'] ?? 'Produk',
          productId: existingProduct['id'],
        );
        return; // 🔴 STOP DI SINI! Jangan biarkan masuk ke _eksekusiSimpan
      }
    }

    // Jika lolos pengecekan (barcode baru atau barcode kosong), baru eksekusi produk baru
    _eksekusiSimpan();
  }

  // void _eksekusiSimpan() async {
  //   try {
  //     await widget.controller.tambahProdukFisik(
  //       name: _namaController.text.trim(),
  //       sellPrice: double.tryParse(_hargaJualController.text) ?? 0.0,
  //       purchasePrice: double.tryParse(_hargaModalController.text) ?? 0.0,
  //       initialStock: double.tryParse(_jumlahStokController.text) ?? 0.0,
  //       barcode: _barcodeController.text.trim().isNotEmpty
  //           ? _barcodeController.text.trim()
  //           : null,
  //       categoryId: _selectedCategoryId,
  //       isFmcg: _selectedFmcgProduct != null,
  //       manufacturer: _selectedFmcgProduct?['manufacturer'],
  //     );

  //     if (mounted) {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         const SnackBar(
  //           content: Text('✅ Produk berhasil disimpan'),
  //           backgroundColor: Colors.green,
  //         ),
  //       );
  //       Navigator.pop(context);
  //     }
  //   } catch (e) {
  //     if (mounted) {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         SnackBar(content: Text('❌ Gagal: $e'), backgroundColor: Colors.red),
  //       );
  //     }
  //   }
  // }

  void _eksekusiSimpan() async {
    try {
      // 💡 Gunakan int.tryParse dan bersihkan karakter non-angka
      final sellPrice =
          int.tryParse(
            _hargaJualController.text.replaceAll(RegExp(r'[^0-9]'), ''),
          ) ??
          0;
      final purchasePrice =
          int.tryParse(
            _hargaModalController.text.replaceAll(RegExp(r'[^0-9]'), ''),
          ) ??
          0;
      final initialStock =
          int.tryParse(
            _jumlahStokController.text.replaceAll(RegExp(r'[^0-9]'), ''),
          ) ??
          0;

      debugPrint("DEBUG: Mengeksekusi simpan produk baru ke database");

      await _controller.tambahProdukFisik(
        name: _namaController.text.trim(),
        sellPrice: sellPrice,
        purchasePrice: purchasePrice,
        initialStock: initialStock,
        unit: _selectedSatuan,
        barcode: _barcodeController.text.trim().isNotEmpty
            ? _barcodeController.text.trim()
            : null,
        categoryId: _selectedCategoryId,
        isFmcg: _selectedFmcgProduct != null,
        manufacturer: _selectedFmcgProduct?['manufacturer'],
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Produk berhasil disimpan ke katalog'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      debugPrint("DEBUG: Error saat melakukan insert: $e");
      if (mounted) {
        String errorMessage = e.toString();
        if (errorMessage.contains("UNIQUE")) {
          errorMessage = "Gagal: Barcode ini sudah terdaftar di sistem toko.";
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Gagal: $errorMessage'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showDuplicateDialog({
    required String productName,
    required int productId,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: const Color(
            0xFF2A2A2A,
          ), // Warna abu gelap sesuai gambar modal
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '$productName sudah ada',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Produk ini sudah ada di katalogmu dengan barcode yang sama. Apakah ini restock produk yang sama?',
                  style: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),

                OutlinedButton(
                  onPressed: () async {
                    // 1. Tutup dialog
                    Navigator.pop(dialogContext);

                    // 2. UI hanya minta data dari Controller (Dumb UI)
                    final productData = await _controller.getProductRestockData(
                      productId,
                    );

                    if (productData == null)
                      return; // Jaga-jaga jika produk terhapus tiba-tiba

                    // 3. Arahkan ke layar Tambah Batch dengan data yang sudah diolah
                    if (mounted) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => TambahBatchScreen(
                            productId: productId,
                            productName: productName,
                            currentStock:
                                (productData['stock_qty'] as num?)?.toInt() ??
                                0,
                            activeBatches:
                                (productData['active_batch_count'] as num?)
                                    ?.toInt() ??
                                0,
                            lastModalPrice:
                                (productData['last_purchase_price'] as num?)
                                    ?.toDouble() ??
                                0.0,
                            defaultSellPrice:
                                (productData['sell_price'] as num?)
                                    ?.toDouble() ??
                                0.0,
                          ),
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.grey.shade600),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Ya, tambah batch restock',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // =======================================================================
  // BUILD UI
  // =======================================================================

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final backgroundColor = colorScheme.surface;
    final cardColor = colorScheme.surfaceContainerHighest;

    final bool isLocked = _selectedFmcgProduct != null;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, child) {
        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            backgroundColor: backgroundColor,
            elevation: 0,
            titleSpacing: 0,
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back_ios_new,
                size: 18,
                color: colorScheme.onSurface,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              "Tambah Produk",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            actions: [
              TextButton(
                onPressed: _prosesSimpanProduk,
                child: const Text(
                  "Simpan",
                  style: TextStyle(
                    color: Color(0xFF00BFA5),
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── BANNER BIRU (Jika pilih FMCG) ──
                  if (isLocked)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue.withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.verified,
                            color: Colors.blue,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              "Terhubung dengan Master Data FMCG. Nama dan barcode telah dikunci.",
                              style: TextStyle(
                                color: Colors.blue.shade200,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // ==========================================
                  // KARTU 1: INFORMASI DASAR
                  // ==========================================
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colorScheme.outlineVariant.withOpacity(0.5),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionTitle("INFORMASI DASAR", colorScheme),
                        const SizedBox(height: 12),

                        // NAMA PRODUK + SCAN SHORTCUT
                        _buildLabel(
                          "NAMA PRODUK",
                          isRequired: true,
                          colorScheme: colorScheme,
                        ),
                        TextFormField(
                          controller: _namaController,
                          readOnly: isLocked, // Kunci jika pilih FMCG
                          style: TextStyle(
                            color: isLocked
                                ? colorScheme.onSurfaceVariant
                                : colorScheme.onSurface,
                            fontSize: 14,
                          ),
                          decoration: _inputDecoration(
                            "Ketik nama produk...",
                            colorScheme,
                            isLocked: isLocked,
                            suffixIcon: isLocked
                                ? Icon(
                                    Icons.lock,
                                    color: colorScheme.onSurfaceVariant,
                                    size: 18,
                                  )
                                : IconButton(
                                    icon: const Icon(
                                      Icons.qr_code_scanner,
                                      color: Color(0xFF00BFA5),
                                    ),
                                    onPressed: _simulasikanScanBarcode,
                                    tooltip: "Scan Barcode",
                                  ),
                          ),
                          validator: (val) => val == null || val.trim().isEmpty
                              ? 'Wajib diisi'
                              : null,
                        ),

                        // AUTOCOMPLETE DROPDOWN (Inline)
                        if (_showSuggestions)
                          Container(
                            margin: const EdgeInsets.only(top: 4),
                            decoration: BoxDecoration(
                              color: colorScheme.surface,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: colorScheme.outlineVariant.withOpacity(
                                  0.5,
                                ),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (_suggestions.isNotEmpty)
                                  ..._suggestions.map(
                                    (p) => InkWell(
                                      onTap: () => _pilihProdukFmcg(p),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            _buildHighlightedText(
                                              p['name'] ?? '',
                                              _namaController.text,
                                              colorScheme,
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              "${p['manufacturer'] ?? 'Umum'} · ${p['barcode'] ?? '-'}",
                                              style: TextStyle(
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),

                                // Footer Saran
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: colorScheme.surfaceContainerHighest
                                        .withOpacity(0.5),
                                    borderRadius: const BorderRadius.vertical(
                                      bottom: Radius.circular(8),
                                    ),
                                  ),
                                  child: Text(
                                    _suggestions.isNotEmpty
                                        ? "💡 Tap salah satu, atau lanjut ketik untuk produk baru"
                                        : "⚠️ Tidak ditemukan di FMCG, akan disimpan sebagai produk baru",
                                    style: TextStyle(
                                      color: _suggestions.isNotEmpty
                                          ? colorScheme.primary
                                          : Colors.orangeAccent,
                                      fontSize: 11,
                                      fontStyle: FontStyle.italic,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 16),

                        // KATEGORI
                        // ==========================================
                        // KATEGORI
                        // ==========================================
                        _buildLabel(
                          "KATEGORI",
                          isRequired: true,
                          colorScheme: colorScheme,
                        ),
                        ListenableBuilder(
                          listenable: _controller,
                          builder: (context, child) {
                            // Ambil data dari SQLite via controller
                            final categories = _controller.kategoriList;

                            // 💡 PENJAGA ANTI-CRASH
                            // Pastikan _selectedCategoryId benar-benar eksis di database lokal sebelum dipasang ke Form
                            bool isValueValid = categories.any(
                              (kat) => kat['id'] == _selectedCategoryId,
                            );
                            int? safeCategoryId = isValueValid
                                ? _selectedCategoryId
                                : null;

                            return DropdownButtonFormField<int>(
                              value: categories.isEmpty ? null : safeCategoryId,
                              dropdownColor: cardColor,
                              style: TextStyle(
                                color: colorScheme.onSurface,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                              icon: Icon(
                                Icons.keyboard_arrow_down,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              decoration: _inputDecoration(
                                categories.isEmpty
                                    ? "Memuat kategori..."
                                    : "-- Pilih kategori --",
                                colorScheme,
                              ),
                              // 💡 Menampilkan seluruh kategori dari database
                              items: categories.isEmpty
                                  ? [
                                      const DropdownMenuItem<int>(
                                        value: null,
                                        child: Text("Memuat..."),
                                      ),
                                    ]
                                  : categories.map((kat) {
                                      return DropdownMenuItem<int>(
                                        value: kat['id'] as int,
                                        child: Text(kat['name'] ?? ''),
                                      );
                                    }).toList(),
                              onChanged: categories.isEmpty
                                  ? null // Matikan klik saat data belum masuk
                                  : (val) {
                                      setState(() {
                                        _selectedCategoryId = val;
                                      });
                                    },
                              validator: (val) =>
                                  val == null ? 'Kategori wajib dipilih' : null,
                            );
                          },
                        ),
                        const SizedBox(height: 16),

                        // HARGA JUAL & SATUAN
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel(
                                    "HARGA JUAL",
                                    isRequired: true,
                                    colorScheme: colorScheme,
                                  ),
                                  TextFormField(
                                    controller: _hargaJualController,
                                    keyboardType: TextInputType.number,
                                    style: TextStyle(
                                      color: colorScheme.onSurface,
                                      fontSize: 14,
                                    ),
                                    decoration: _inputDecoration(
                                      "Rp 0",
                                      colorScheme,
                                    ),
                                    validator: (val) =>
                                        val == null || val.isEmpty
                                        ? 'Wajib diisi'
                                        : null,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel(
                                    "SATUAN",
                                    isRequired: true,
                                    colorScheme: colorScheme,
                                  ),
                                  DropdownButtonFormField<String>(
                                    value: _selectedSatuan,
                                    dropdownColor: cardColor,
                                    style: TextStyle(
                                      color: colorScheme.onSurface,
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    icon: Icon(
                                      Icons.keyboard_arrow_down,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                    decoration: _inputDecoration(
                                      "",
                                      colorScheme,
                                    ),
                                    items: _satuanList.map((String val) {
                                      return DropdownMenuItem(
                                        value: val,
                                        child: Text(val),
                                      );
                                    }).toList(),
                                    onChanged: (val) =>
                                        setState(() => _selectedSatuan = val!),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // BARCODE
                        _buildLabel(
                          "BARCODE",
                          subtitle: "(OPSIONAL)",
                          colorScheme: colorScheme,
                        ),
                        TextFormField(
                          controller: _barcodeController,
                          readOnly: isLocked, // Kunci jika pilih FMCG
                          style: TextStyle(
                            color: isLocked
                                ? colorScheme.onSurfaceVariant
                                : colorScheme.onSurface,
                            fontSize: 14,
                          ),
                          decoration: _inputDecoration(
                            "Kosongkan jika tidak ada",
                            colorScheme,
                            isLocked: isLocked,
                            suffixIcon: isLocked
                                ? Icon(
                                    Icons.lock,
                                    color: colorScheme.onSurfaceVariant,
                                    size: 18,
                                  )
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ==========================================
                  // KARTU 2: STOK AWAL
                  // ==========================================
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colorScheme.outlineVariant.withOpacity(0.5),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionTitle("STOK AWAL", colorScheme),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel(
                                    "JUMLAH",
                                    isRequired: true,
                                    colorScheme: colorScheme,
                                  ),
                                  TextFormField(
                                    controller: _jumlahStokController,
                                    keyboardType: TextInputType.number,
                                    style: TextStyle(
                                      color: colorScheme.onSurface,
                                      fontSize: 14,
                                    ),
                                    decoration: _inputDecoration(
                                      "0",
                                      colorScheme,
                                    ),
                                    validator: (val) =>
                                        val == null || val.isEmpty
                                        ? 'Wajib diisi'
                                        : null,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel(
                                    "HARGA MODAL",
                                    isRequired: true,
                                    colorScheme: colorScheme,
                                  ),
                                  TextFormField(
                                    controller: _hargaModalController,
                                    keyboardType: TextInputType.number,
                                    style: TextStyle(
                                      color: colorScheme.onSurface,
                                      fontSize: 14,
                                    ),
                                    decoration: _inputDecoration(
                                      "Rp 0",
                                      colorScheme,
                                    ),
                                    validator: (val) {
                                      final stok =
                                          double.tryParse(
                                            _jumlahStokController.text,
                                          ) ??
                                          0.0;
                                      if (stok > 0 &&
                                          (val == null || val.isEmpty)) {
                                        return 'Wajib diisi';
                                      }
                                      return null;
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ==========================================
                  // FOOTER ACTIONS
                  // ==========================================
                  OutlinedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const TambahJasaScreen(),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: BorderSide(
                        color: colorScheme.outlineVariant.withOpacity(0.5),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      "+ Tambah layanan jasa sebagai gantinya",
                      style: TextStyle(
                        color: colorScheme.onSurface,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        decoration: TextDecoration.underline,
                        decorationColor: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: _prosesSimpanProduk,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1A1A1A),
                      foregroundColor: colorScheme.onSurface,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(
                          color: colorScheme.outlineVariant.withOpacity(0.3),
                        ),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      "Simpan Produk",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // --- WIDGET BUILDER HELPERS ---

  Widget _buildSectionTitle(String title, ColorScheme colorScheme) {
    return Text(
      title,
      style: TextStyle(
        color: colorScheme.onSurfaceVariant,
        fontSize: 12,
        fontWeight: FontWeight.bold,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildLabel(
    String title, {
    bool isRequired = false,
    String? subtitle,
    required ColorScheme colorScheme,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: RichText(
        text: TextSpan(
          text: title,
          style: TextStyle(
            color: colorScheme.onSurfaceVariant,
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
          children: [
            if (subtitle != null)
              TextSpan(
                text: " $subtitle",
                style: TextStyle(
                  fontWeight: FontWeight.normal,
                  color: colorScheme.onSurfaceVariant.withOpacity(0.7),
                ),
              ),
            if (isRequired)
              const TextSpan(
                text: ' *',
                style: TextStyle(color: Colors.redAccent, fontSize: 14),
              ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(
    String hint,
    ColorScheme colorScheme, {
    Widget? suffixIcon,
    bool isLocked = false,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: colorScheme.onSurfaceVariant.withOpacity(0.4),
        fontSize: 14,
      ),
      filled: true,
      fillColor: isLocked
          ? colorScheme.surface.withOpacity(0.5)
          : colorScheme.surface, // Warna beda jika terkunci
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      isDense: true,
      suffixIcon: suffixIcon,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
          color: colorScheme.outlineVariant.withOpacity(0.4),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
          color: colorScheme.outlineVariant.withOpacity(0.4),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
          color: isLocked
              ? colorScheme.outlineVariant.withOpacity(0.4)
              : colorScheme.primary,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
    );
  }

  /// Membuat teks dengan highlight kuning ala pencarian Google
  Widget _buildHighlightedText(
    String text,
    String keyword,
    ColorScheme colorScheme,
  ) {
    if (keyword.isEmpty)
      return Text(
        text,
        style: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      );

    final lowerText = text.toLowerCase();
    final lowerKeyword = keyword.toLowerCase();
    int startIndex = 0;
    List<TextSpan> spans = [];

    while (true) {
      final index = lowerText.indexOf(lowerKeyword, startIndex);
      if (index == -1) {
        spans.add(
          TextSpan(
            text: text.substring(startIndex),
            style: TextStyle(
              color: colorScheme.onSurface,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        );
        break;
      }
      if (index > startIndex) {
        spans.add(
          TextSpan(
            text: text.substring(startIndex, index),
            style: TextStyle(
              color: colorScheme.onSurface,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        );
      }
      spans.add(
        TextSpan(
          text: text.substring(index, index + keyword.length),
          style: TextStyle(
            color: Colors.yellowAccent, // Highlight kuning
            backgroundColor: Colors.yellow.withOpacity(0.2),
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
      startIndex = index + keyword.length;
    }

    return RichText(text: TextSpan(children: spans));
  }
}
