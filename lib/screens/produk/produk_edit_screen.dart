import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kasir_kecil/controllers/produk_controller.dart';

class EditProdukScreen extends StatefulWidget {
  final int productId;

  const EditProdukScreen({super.key, required this.productId});

  @override
  State<EditProdukScreen> createState() => _EditProdukScreenState();
}

class _EditProdukScreenState extends State<EditProdukScreen> {
  int? _cariCategoryId(String namaKategori) {
    try {
      // Mencari baris kategori yang kolom 'name'-nya cocok (case-insensitive agar lebih aman)
      final kategoriDitemukan = _controller.kategoriList.firstWhere(
        (element) =>
            element['name'].toString().toLowerCase() ==
            namaKategori.toLowerCase(),
      );

      // Mengembalikan id dari kategori yang ditemukan
      return kategoriDitemukan['id'] as int?;
    } catch (e) {
      // Jika tidak ditemukan di database, kembalikan null
      return null;
    }
  }

  final _formKey = GlobalKey<FormState>();

  // ilate init
  late final ProdukController _controller;

  // Controller untuk form fields
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _hargaJualController = TextEditingController();
  final TextEditingController _barcodeController = TextEditingController();

  String _selectedKategori = 'Makanan & Minuman';
  final Set<int> _batchDipilih = {};
  String _selectedSatuan = 'pcs';

  // Mock list data untuk dropdown (bisa disesuaikan dengan controller kamu)
  List<String> get _listKategori {
    return _controller.kategoriList
        .map((kategori) => kategori['name'].toString())
        .toList();
  }

  final List<String> _listSatuan = ['pcs', 'pack', 'renceng', 'botol'];

  @override
  void initState() {
    super.initState();
    _controller = context.read<ProdukController>();

    final product = _controller.selectedProduct;

    // Guard: pastikan data yang ada di controller memang untuk productId ini.
    // Kalau tidak cocok (atau null), berarti screen ini diakses tanpa lewat
    // Detail dulu — baru di sini query manual sebagai fallback.
    if (product == null || product['id'] != widget.productId) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await _controller.loadProductDetails(widget.productId);
        _isiFormDariController();
      });
    } else {
      _isiFormDariController();
    }
  }

  void _isiFormDariController() {
    final product = _controller.selectedProduct;
    if (product == null) return;
    setState(() {
      _namaController.text = product['name'] ?? '';
      _hargaJualController.text =
          (product['sell_price'] as num?)?.toString() ?? '0';
      _barcodeController.text = product['barcode'] ?? '';
      _selectedKategori = product['category_name'] ?? _selectedKategori;
      _selectedSatuan = product['unit'] ?? _selectedSatuan;
    });
  }

  @override
  void dispose() {
    _namaController.dispose();
    _hargaJualController.dispose();
    _barcodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> kategoriList = _controller.kategoriList;
    // Menyesuaikan warna tema gelap (dark mode) mirip dengan gambar mockup
    // Ganti blok inisialisasi tema kamu dengan ini:
    final ThemeData darkTheme = ThemeData.dark();
    final colorScheme = darkTheme.colorScheme.copyWith(
      surface: const Color(0xFF1E1E24),
      primary: Colors.green, // 🟢 Diubah dari emerald ke green
      error: const Color(0xFFCF6679),
    );

    const labelStyle = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.bold,
      color: Colors.grey,
      letterSpacing: 0.5,
    );

    return Theme(
      data: darkTheme.copyWith(colorScheme: colorScheme),
      child: Scaffold(
        backgroundColor: colorScheme.background,
        appBar: AppBar(
          backgroundColor: colorScheme.surface,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 18),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            "Edit Produk",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          actions: [
            TextButton(
              onPressed: _simpanPerubahan,
              child: Text(
                "Simpan",
                style: TextStyle(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 🔵 1. BANNER INFORMASI DATA FMCG (Hanya muncul jika productId FMCG)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue.withOpacity(0.3)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline,
                          color: Colors.blue,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                "Data dari FMCG",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue,
                                  fontSize: 13,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                "Nama dan barcode terkunci. Hanya harga jual yang bisa diubah.",
                                style: TextStyle(
                                  color: Colors.blue,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // CONTAINER UTAMA GRID FORM
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("INFORMASI DASAR", style: labelStyle),
                        const SizedBox(height: 12),

                        // FIELD: NAMA PRODUK
                        const Text("NAMA PRODUK", style: labelStyle),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _namaController,
                          // Terkunci jika FMCG
                          decoration: _buildInputDecoration(
                            hint: "Masukkan nama productId",

                            colorScheme: colorScheme,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // FIELD: KATEGORI
                        const Text("KATEGORI", style: labelStyle),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          value: _selectedKategori,
                          items: _listKategori.map((String value) {
                            return DropdownMenuItem<String>(
                              value: value,
                              child: Text(value),
                            );
                          }).toList(),
                          onChanged: (newValue) {
                            setState(() => _selectedKategori = newValue!);
                          },
                          decoration: _buildInputDecoration(
                            colorScheme: colorScheme,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // FIELD: HARGA JUAL
                        const Text("HARGA JUAL", style: labelStyle),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _hargaJualController,
                          keyboardType: TextInputType.number,
                          decoration: _buildInputDecoration(
                            hint: "0",
                            colorScheme: colorScheme,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // BARISAN SATUAN & BARCODE
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // DROPDOWN SATUAN
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text("SATUAN", style: labelStyle),
                                  const SizedBox(height: 6),
                                  DropdownButtonFormField<String>(
                                    value: _selectedSatuan,
                                    items: _listSatuan.map((String value) {
                                      return DropdownMenuItem<String>(
                                        value: value,
                                        child: Text(value),
                                      );
                                    }).toList(),
                                    onChanged: (newValue) {
                                      setState(
                                        () => _selectedSatuan = newValue!,
                                      );
                                    },
                                    decoration: _buildInputDecoration(
                                      colorScheme: colorScheme,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),

                            // FIELD BARCODE (Hanya di layout manual sebelah kanan mockup)
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text("BARCODE", style: labelStyle),
                                  const SizedBox(height: 6),
                                  TextFormField(
                                    controller: _barcodeController,
                                    decoration: _buildInputDecoration(
                                      hint: "Scan atau isi manual",
                                      colorScheme: colorScheme,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        // FIELD BARCODE KONDISI FMCG (Penuh di bawah seperti mockup kiri)
                        const SizedBox(height: 16),
                        const Text("BARCODE", style: labelStyle),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _barcodeController,
                          readOnly: true,
                          decoration: _buildInputDecoration(
                            isLocked: true,
                            colorScheme: colorScheme,
                            suffixText: "Terkunci — dari database FMCG",
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 🟢 TOMBOL SIMPAN PERUBAHAN (Bawah)
                  ElevatedButton(
                    onPressed: _simpanPerubahan,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(color: Colors.white24),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      "Simpan perubahan",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 🔴 TOMBOL HAPUS PRODUK
                  ElevatedButton(
                    onPressed: _hapusProduk,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: colorScheme.error,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: BorderSide(
                        color: colorScheme.error.withOpacity(0.5),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      "Hapus productId ini",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Helper membuat style dekorasi input border agar konsisten
  InputDecoration _buildInputDecoration({
    String? hint,
    bool isLocked = false,
    required ColorScheme colorScheme,
    String? suffixText,
  }) {
    return InputDecoration(
      hintText: hint,
      helperText: suffixText,
      helperStyle: const TextStyle(color: Colors.grey, fontSize: 11),
      fillColor: isLocked
          ? Colors.black26
          : colorScheme.surfaceVariant.withOpacity(0.5),
      filled: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.white10),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: colorScheme.primary.withOpacity(0.5)),
      ),
    );
  }

  // void _simpanPerubahan() {
  //   if (_formKey.currentState!.validate()) {
  //     // TODO: Tempelkan map callback/fungsi update kamu di sini
  //     Navigator.pop(context);
  //   }
  // }

  void _simpanPerubahan() async {
    if (!_formKey.currentState!.validate()) return;

    final sellPrice =
        double.tryParse(
          _hargaJualController.text.replaceAll(RegExp(r'[^0-9]'), ''),
        ) ??
        0.0;

    final categoryId = _cariCategoryId(_selectedKategori);

    try {
      final hasil = await _controller.editProdukDenganDeteksiBatch(
        productId: widget.productId,
        name: _namaController.text.trim(),
        sellPriceBaru: sellPrice,
        barcode: _barcodeController.text.trim().isNotEmpty
            ? _barcodeController.text.trim()
            : null,
        categoryId: categoryId,
      );

      if (!mounted) return;

      // Kalau ada batch yang terdampak perubahan harga, tanya dulu
      // ke user mana yang mau dikunci di harga lama.
      final List<Map<String, dynamic>> batchTerdampak =
          List<Map<String, dynamic>>.from(hasil['batch_terdampak'] ?? []);

      if (batchTerdampak.isNotEmpty) {
        await _tampilkanDialogPilihBatch(
          batchTerdampak: batchTerdampak,
          hargaLama: hasil['harga_lama'] as double,
          hargaBaru: hasil['harga_baru'] as double,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Produk berhasil diperbarui'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Gagal menyimpan: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _tampilkanDialogPilihBatch({
    required List<Map<String, dynamic>> batchTerdampak,
    required double hargaLama,
    required double hargaBaru,
  }) async {
    // Reset pilihan setiap kali dialog dibuka
    _batchDipilih.clear();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: const Color(0xFF2A2A2A),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Harga jual berubah',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Harga jual berubah dari Rp ${hargaLama.toStringAsFixed(0)} '
                      'menjadi Rp ${hargaBaru.toStringAsFixed(0)}.\n'
                      '${batchTerdampak.length} batch stok lama akan otomatis '
                      'ikut harga baru. Pilih batch yang mau dipertahankan '
                      'di harga lama (Rp ${hargaLama.toStringAsFixed(0)}):',
                      style: TextStyle(
                        color: Colors.grey.shade400,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ── Daftar batch dengan checkbox ──
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 280),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: batchTerdampak.length,
                        separatorBuilder: (_, __) =>
                            Divider(color: Colors.grey.shade800, height: 1),
                        itemBuilder: (context, index) {
                          final batch = batchTerdampak[index];
                          final int batchId = batch['id'] as int;
                          final double qtySisa =
                              (batch['qty_remaining'] as num?)?.toDouble() ?? 0;
                          final String rawDate =
                              batch['received_at']?.toString() ?? '-';
                          final String tanggal = rawDate.length > 10
                              ? rawDate.substring(0, 10)
                              : rawDate;

                          return CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            activeColor: Colors.green,
                            checkColor: Colors.white,
                            title: Text(
                              'Batch $tanggal',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              'Sisa $qtySisa unit',
                              style: TextStyle(
                                color: Colors.grey.shade500,
                                fontSize: 12,
                              ),
                            ),
                            value: _batchDipilih.contains(batchId),
                            onChanged: (checked) {
                              setDialogState(() {
                                if (checked == true) {
                                  _batchDipilih.add(batchId);
                                } else {
                                  _batchDipilih.remove(batchId);
                                }
                              });
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── Tombol aksi ──
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: Colors.grey.shade600),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text(
                              'Lewati, ikut harga baru',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {
                              if (_batchDipilih.isNotEmpty) {
                                await _controller.terapkanPilihanHargaLama(
                                  productId: widget.productId,
                                  batchIdsDipertahankan: _batchDipilih.toList(),
                                  hargaLama: hargaLama,
                                );
                              }
                              if (dialogContext.mounted) {
                                Navigator.pop(dialogContext);
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text(
                              'Lanjutkan',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _hapusProduk() {
    // Tempelkan dialog konfirmasi hapus kamu di sini
  }
}

// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';

// import 'package:kasir_kecil/controllers/produk_controller.dart';
// import 'package:kasir_kecil/screens/produk/tambah_batch_screen.dart';
// import 'package:kasir_kecil/screens/produk/tambah_jasa_screen.dart';

// class EditProdukScreen extends StatefulWidget {
//   final int productId;

//   const EditProdukScreen({super.key, required this.productId});
//   @override
//   State<EditProdukScreen> createState() => _EditProdukScreenState();
// }

// class _EditProdukScreenState extends State<EditProdukScreen> {
//   late final ProdukController _controller;
//   final _formKey = GlobalKey<FormState>();

//   // ── Form Controllers ──
//   final TextEditingController _namaController = TextEditingController();
//   final TextEditingController _hargaJualController = TextEditingController();
//   final TextEditingController _barcodeController = TextEditingController();
//   final TextEditingController _jumlahStokController = TextEditingController();
//   final TextEditingController _hargaModalController = TextEditingController();

//   // ── Form State Internal ──
//   int? _selectedCategoryId;
//   String _selectedSatuan = 'pcs';
//   final List<String> _satuanList = ['pcs', 'kg', 'liter', 'box', 'pack'];

//   // ── State Autocomplete FMCG ──
//   bool _showSuggestions = false;
//   List<Map<String, dynamic>> _suggestions = [];
//   Map<String, dynamic>?
//   _selectedFmcgProduct; // Jika tidak null, field Nama & Barcode terkunci

//   @override
//   void initState() {
//     super.initState();

//     _controller = context.read<ProdukController>();
//     // Pastikan data FMCG sudah dimuat dari SQLite
//     if (_controller.fmcgList.isEmpty) {
//       _controller.loadFmcgDatabase();
//     }

//     if (_controller.kategoriList.isEmpty) {
//       _controller.loadDataInit();
//     }

//     // Listener untuk Autocomplete Search
//     _namaController.addListener(_onSearchChanged);
//   }

//   @override
//   void dispose() {
//     _namaController.removeListener(_onSearchChanged);
//     _namaController.dispose();
//     _hargaJualController.dispose();
//     _barcodeController.dispose();
//     _jumlahStokController.dispose();
//     _hargaModalController.dispose();
//     super.dispose();
//   }

//   // =======================================================================
//   // LOGIKA UX: AUTOCOMPLETE & FMCG
//   // =======================================================================

//   void _onSearchChanged() {
//     final keyword = _namaController.text.trim().toLowerCase();

//     // Jika user sedang edit/hapus setelah memilih FMCG, buka kunci form
//     if (_selectedFmcgProduct != null &&
//         keyword != _selectedFmcgProduct!['name'].toString().toLowerCase()) {
//       setState(() {
//         _selectedFmcgProduct = null;
//         _barcodeController.clear();
//       });
//     }

//     if (keyword.isEmpty) {
//       setState(() {
//         _showSuggestions = false;
//         _suggestions = [];
//       });
//       return;
//     }

//     // Hindari trigger pencarian jika text sama dengan FMCG yang sudah dipilih
//     if (_selectedFmcgProduct != null &&
//         keyword == _selectedFmcgProduct!['name'].toString().toLowerCase()) {
//       return;
//     }

//     // Filter daftar FMCG dari Controller
//     final list = _controller.fmcgList.where((p) {
//       final name = (p['name'] ?? '').toString().toLowerCase();
//       final barcode = (p['barcode'] ?? '').toString().toLowerCase();
//       return name.contains(keyword) || barcode.contains(keyword);
//     }).toList();

//     setState(() {
//       _suggestions = list.take(5).toList(); // Ambil 5 teratas
//       _showSuggestions = true;
//     });
//   }

//   void _pilihProdukFmcg(Map<String, dynamic> fmcg) {
//     // 1. Matikan dropdown & keyboard
//     setState(() {
//       _showSuggestions = false;
//       FocusScope.of(context).unfocus();
//     });

//     // 2. LOGIKA DEBUG: Cek apakah flag duplikat terdeteksi
//     debugPrint(
//       "DEBUG: FMCG Data: $fmcg",
//     ); // Cek di console log apakah is_already_exist benar-benar ada dan nilainya 1

//     // 3. Jika produk sudah ada di katalog toko, munculkan dialog
//     if (fmcg['is_already_exist'] == 1 || fmcg['is_already_exist'] == true) {
//       debugPrint("DEBUG: Duplikat terdeteksi, memunculkan dialog...");
//       _showDuplicateDialog(
//         productName: fmcg['existing_product_name'] ?? fmcg['name'] ?? 'Produk',
//         productId: fmcg['existing_product_id'] ?? 0,
//       );
//       return;
//     }

//     // 4. Jika produk baru, baru lakukan pengisian field
//     setState(() {
//       _selectedFmcgProduct = fmcg;
//       _namaController.text = fmcg['name'] ?? '';
//       _barcodeController.text = fmcg['barcode']?.toString() ?? '';
//       // ... (lanjutkan set kategori/satuan)
//     });
//   }

//   void _simulasikanScanBarcode() {
//     // TODO: Ganti dengan pemanggilan library scanner sungguhan
//     // Contoh mock: User scan barcode Indomie
//     _namaController.text =
//         "8999999045055"; // Ini akan men-trigger _onSearchChanged
//   }

//   // =======================================================================
//   // LOGIKA UX: SIMPAN & DIALOG
//   // =======================================================================

//   void _prosesSimpanProduk() async {
//     if (!_formKey.currentState!.validate()) return;

//     final barcode = _barcodeController.text.trim();

//     debugPrint("DEBUG: Menjalankan _prosesSimpanProduk");
//     debugPrint(
//       "DEBUG: _selectedFmcgProduct is null: ${_selectedFmcgProduct == null}",
//     );
//     debugPrint("DEBUG: Barcode yang akan dicek: '$barcode'");

//     // 💡 SEKARANG: Mau manual atau quick-fill, jika barcodenya ada isinya, WAJIB CEK KE TOKO
//     if (barcode.isNotEmpty) {
//       final checkResult = await _controller.checkDuplicateBarcode(barcode);
//       final status = checkResult['status'];

//       debugPrint("DEBUG: Hasil checkDuplicateBarcode -> Status: $status");

//       // Jika status menyatakan produk sudah ada di katalog tokomu
//       if (status == 'exist_restock' || status == 'exist_alias_restock') {
//         final existingProduct = checkResult['product'];
//         debugPrint(
//           "DEBUG: Duplikat ditemukan! Memunculkan dialog restock untuk ID: ${existingProduct['id']}",
//         );

//         _showDuplicateDialog(
//           productName: existingProduct['name'] ?? 'Produk',
//           productId: existingProduct['id'],
//         );
//         return; // 🔴 STOP DI SINI! Jangan biarkan masuk ke _eksekusiSimpan
//       }
//     }

//     // Jika lolos pengecekan (barcode baru atau barcode kosong), baru eksekusi produk baru
//     _eksekusiSimpan();
//   }

//   // void _eksekusiSimpan() async {
//   //   try {
//   //     await widget.controller.tambahProdukFisik(
//   //       name: _namaController.text.trim(),
//   //       sellPrice: double.tryParse(_hargaJualController.text) ?? 0.0,
//   //       purchasePrice: double.tryParse(_hargaModalController.text) ?? 0.0,
//   //       initialStock: double.tryParse(_jumlahStokController.text) ?? 0.0,
//   //       barcode: _barcodeController.text.trim().isNotEmpty
//   //           ? _barcodeController.text.trim()
//   //           : null,
//   //       categoryId: _selectedCategoryId,
//   //       isFmcg: _selectedFmcgProduct != null,
//   //       manufacturer: _selectedFmcgProduct?['manufacturer'],
//   //     );

//   //     if (mounted) {
//   //       ScaffoldMessenger.of(context).showSnackBar(
//   //         const SnackBar(
//   //           content: Text('✅ Produk berhasil disimpan'),
//   //           backgroundColor: Colors.green,
//   //         ),
//   //       );
//   //       Navigator.pop(context);
//   //     }
//   //   } catch (e) {
//   //     if (mounted) {
//   //       ScaffoldMessenger.of(context).showSnackBar(
//   //         SnackBar(content: Text('❌ Gagal: $e'), backgroundColor: Colors.red),
//   //       );
//   //     }
//   //   }
//   // }

//   void _eksekusiSimpan() async {
//     try {
//       // 💡 Gunakan int.tryParse dan bersihkan karakter non-angka
//       final sellPrice =
//           int.tryParse(
//             _hargaJualController.text.replaceAll(RegExp(r'[^0-9]'), ''),
//           ) ??
//           0;
//       final purchasePrice =
//           int.tryParse(
//             _hargaModalController.text.replaceAll(RegExp(r'[^0-9]'), ''),
//           ) ??
//           0;
//       final initialStock =
//           int.tryParse(
//             _jumlahStokController.text.replaceAll(RegExp(r'[^0-9]'), ''),
//           ) ??
//           0;

//       debugPrint("DEBUG: Mengeksekusi simpan produk baru ke database");

//       await _controller.tambahProdukFisik(
//         name: _namaController.text.trim(),
//         sellPrice: sellPrice,
//         purchasePrice: purchasePrice,
//         initialStock: initialStock,
//         unit: _selectedSatuan,
//         barcode: _barcodeController.text.trim().isNotEmpty
//             ? _barcodeController.text.trim()
//             : null,
//         categoryId: _selectedCategoryId,
//         isFmcg: _selectedFmcgProduct != null,
//         manufacturer: _selectedFmcgProduct?['manufacturer'],
//       );

//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text('✅ Produk berhasil disimpan ke katalog'),
//             backgroundColor: Colors.green,
//           ),
//         );
//         Navigator.pop(context);
//       }
//     } catch (e) {
//       debugPrint("DEBUG: Error saat melakukan insert: $e");
//       if (mounted) {
//         String errorMessage = e.toString();
//         if (errorMessage.contains("UNIQUE")) {
//           errorMessage = "Gagal: Barcode ini sudah terdaftar di sistem toko.";
//         }

//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('❌ Gagal: $errorMessage'),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     }
//   }

//   void _showDuplicateDialog({
//     required String productName,
//     required int productId,
//   }) {
//     final colorScheme = Theme.of(context).colorScheme;

//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (BuildContext dialogContext) {
//         return Dialog(
//           backgroundColor: const Color(
//             0xFF2A2A2A,
//           ), // Warna abu gelap sesuai gambar modal
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(16),
//           ),
//           child: Padding(
//             padding: const EdgeInsets.all(20.0),
//             child: Column(
//               mainAxisSize: MainAxisSize.min,
//               crossAxisAlignment: CrossAxisAlignment.stretch,
//               children: [
//                 Text(
//                   '$productName sudah ada',
//                   style: const TextStyle(
//                     color: Colors.white,
//                     fontSize: 16,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//                 const SizedBox(height: 8),
//                 Text(
//                   'Produk ini sudah ada di katalogmu dengan barcode yang sama. Apakah ini restock produk yang sama?',
//                   style: TextStyle(
//                     color: Colors.grey.shade400,
//                     fontSize: 13,
//                     height: 1.4,
//                   ),
//                 ),
//                 const SizedBox(height: 24),

//                 OutlinedButton(
//                   onPressed: () async {
//                     // 1. Tutup dialog
//                     Navigator.pop(dialogContext);

//                     // 2. UI hanya minta data dari Controller (Dumb UI)
//                     final productData = await _controller.getProductRestockData(
//                       productId,
//                     );

//                     if (productData == null)
//                       return; // Jaga-jaga jika produk terhapus tiba-tiba

//                     // 3. Arahkan ke layar Tambah Batch dengan data yang sudah diolah
//                     if (mounted) {
//                       Navigator.push(
//                         context,
//                         MaterialPageRoute(
//                           builder: (context) => TambahBatchScreen(
//                             productId: productId,
//                             productName: productName,
//                             currentStock:
//                                 (productData['stock_qty'] as num?)?.toInt() ??
//                                 0,
//                             activeBatches:
//                                 (productData['active_batch_count'] as num?)
//                                     ?.toInt() ??
//                                 0,
//                             lastModalPrice:
//                                 (productData['last_purchase_price'] as num?)
//                                     ?.toDouble() ??
//                                 0.0,
//                             defaultSellPrice:
//                                 (productData['sell_price'] as num?)
//                                     ?.toDouble() ??
//                                 0.0,
//                           ),
//                         ),
//                       );
//                     }
//                   },
//                   style: OutlinedButton.styleFrom(
//                     side: BorderSide(color: Colors.grey.shade600),
//                     padding: const EdgeInsets.symmetric(vertical: 14),
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                   ),
//                   child: const Text(
//                     'Ya, tambah batch restock',
//                     style: TextStyle(
//                       color: Colors.white,
//                       fontWeight: FontWeight.bold,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         );
//       },
//     );
//   }

//   // =======================================================================
//   // BUILD UI
//   // =======================================================================

//   @override
//   Widget build(BuildContext context) {
//     final colorScheme = Theme.of(context).colorScheme;
//     final backgroundColor = colorScheme.surface;
//     final cardColor = colorScheme.surfaceContainerHighest;

//     final bool isLocked = _selectedFmcgProduct != null;

//     return ListenableBuilder(
//       listenable: _controller,
//       builder: (context, child) {
//         return Scaffold(
//           backgroundColor: backgroundColor,
//           appBar: AppBar(
//             backgroundColor: backgroundColor,
//             elevation: 0,
//             titleSpacing: 0,
//             leading: IconButton(
//               icon: Icon(
//                 Icons.arrow_back_ios_new,
//                 size: 18,
//                 color: colorScheme.onSurface,
//               ),
//               onPressed: () => Navigator.pop(context),
//             ),
//             title: Text(
//               "Tambah Produk",
//               style: TextStyle(
//                 fontSize: 18,
//                 fontWeight: FontWeight.bold,
//                 color: colorScheme.onSurface,
//               ),
//             ),
//             actions: [
//               TextButton(
//                 onPressed: _prosesSimpanProduk,
//                 child: const Text(
//                   "Simpan",
//                   style: TextStyle(
//                     color: Color(0xFF00BFA5),
//                     fontSize: 16,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//               ),
//               const SizedBox(width: 8),
//             ],
//           ),
//           body: SingleChildScrollView(
//             padding: const EdgeInsets.all(16.0),
//             child: Form(
//               key: _formKey,
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.stretch,
//                 children: [
//                   // ── BANNER BIRU (Jika pilih FMCG) ──
//                   if (isLocked)
//                     Container(
//                       margin: const EdgeInsets.only(bottom: 16),
//                       padding: const EdgeInsets.all(12),
//                       decoration: BoxDecoration(
//                         color: Colors.blue.withOpacity(0.15),
//                         borderRadius: BorderRadius.circular(8),
//                         border: Border.all(color: Colors.blue.withOpacity(0.3)),
//                       ),
//                       child: Row(
//                         children: [
//                           const Icon(
//                             Icons.verified,
//                             color: Colors.blue,
//                             size: 20,
//                           ),
//                           const SizedBox(width: 8),
//                           Expanded(
//                             child: Text(
//                               "Terhubung dengan Master Data FMCG. Nama dan barcode telah dikunci.",
//                               style: TextStyle(
//                                 color: Colors.blue.shade200,
//                                 fontSize: 12,
//                               ),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),

//                   // ==========================================
//                   // KARTU 1: INFORMASI DASAR
//                   // ==========================================
//                   Container(
//                     padding: const EdgeInsets.all(16),
//                     decoration: BoxDecoration(
//                       color: cardColor,
//                       borderRadius: BorderRadius.circular(12),
//                       border: Border.all(
//                         color: colorScheme.outlineVariant.withOpacity(0.5),
//                       ),
//                     ),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         _buildSectionTitle("INFORMASI DASAR", colorScheme),
//                         const SizedBox(height: 12),

//                         // NAMA PRODUK + SCAN SHORTCUT
//                         _buildLabel(
//                           "NAMA PRODUK",
//                           isRequired: true,
//                           colorScheme: colorScheme,
//                         ),
//                         TextFormField(
//                           controller: _namaController,
//                           readOnly: isLocked, // Kunci jika pilih FMCG
//                           style: TextStyle(
//                             color: isLocked
//                                 ? colorScheme.onSurfaceVariant
//                                 : colorScheme.onSurface,
//                             fontSize: 14,
//                           ),
//                           decoration: _inputDecoration(
//                             "Ketik nama produk...",
//                             colorScheme,
//                             isLocked: isLocked,
//                             suffixIcon: isLocked
//                                 ? Icon(
//                                     Icons.lock,
//                                     color: colorScheme.onSurfaceVariant,
//                                     size: 18,
//                                   )
//                                 : IconButton(
//                                     icon: const Icon(
//                                       Icons.qr_code_scanner,
//                                       color: Color(0xFF00BFA5),
//                                     ),
//                                     onPressed: _simulasikanScanBarcode,
//                                     tooltip: "Scan Barcode",
//                                   ),
//                           ),
//                           validator: (val) => val == null || val.trim().isEmpty
//                               ? 'Wajib diisi'
//                               : null,
//                         ),

//                         // AUTOCOMPLETE DROPDOWN (Inline)
//                         if (_showSuggestions)
//                           Container(
//                             margin: const EdgeInsets.only(top: 4),
//                             decoration: BoxDecoration(
//                               color: colorScheme.surface,
//                               borderRadius: BorderRadius.circular(8),
//                               border: Border.all(
//                                 color: colorScheme.outlineVariant.withOpacity(
//                                   0.5,
//                                 ),
//                               ),
//                             ),
//                             child: Column(
//                               crossAxisAlignment: CrossAxisAlignment.stretch,
//                               children: [
//                                 if (_suggestions.isNotEmpty)
//                                   ..._suggestions.map(
//                                     (p) => InkWell(
//                                       onTap: () => _pilihProdukFmcg(p),
//                                       child: Padding(
//                                         padding: const EdgeInsets.symmetric(
//                                           horizontal: 14,
//                                           vertical: 12,
//                                         ),
//                                         child: Column(
//                                           crossAxisAlignment:
//                                               CrossAxisAlignment.start,
//                                           children: [
//                                             _buildHighlightedText(
//                                               p['name'] ?? '',
//                                               _namaController.text,
//                                               colorScheme,
//                                             ),
//                                             const SizedBox(height: 4),
//                                             Text(
//                                               "${p['manufacturer'] ?? 'Umum'} · ${p['barcode'] ?? '-'}",
//                                               style: TextStyle(
//                                                 color: colorScheme
//                                                     .onSurfaceVariant,
//                                                 fontSize: 11,
//                                               ),
//                                             ),
//                                           ],
//                                         ),
//                                       ),
//                                     ),
//                                   ),

//                                 // Footer Saran
//                                 Container(
//                                   padding: const EdgeInsets.all(10),
//                                   decoration: BoxDecoration(
//                                     color: colorScheme.surfaceContainerHighest
//                                         .withOpacity(0.5),
//                                     borderRadius: const BorderRadius.vertical(
//                                       bottom: Radius.circular(8),
//                                     ),
//                                   ),
//                                   child: Text(
//                                     _suggestions.isNotEmpty
//                                         ? "💡 Tap salah satu, atau lanjut ketik untuk produk baru"
//                                         : "⚠️ Tidak ditemukan di FMCG, akan disimpan sebagai produk baru",
//                                     style: TextStyle(
//                                       color: _suggestions.isNotEmpty
//                                           ? colorScheme.primary
//                                           : Colors.orangeAccent,
//                                       fontSize: 11,
//                                       fontStyle: FontStyle.italic,
//                                     ),
//                                     textAlign: TextAlign.center,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                         const SizedBox(height: 16),

//                         // KATEGORI
//                         // ==========================================
//                         // KATEGORI
//                         // ==========================================
//                         _buildLabel(
//                           "KATEGORI",
//                           isRequired: true,
//                           colorScheme: colorScheme,
//                         ),
//                         ListenableBuilder(
//                           listenable: _controller,
//                           builder: (context, child) {
//                             // Ambil data dari SQLite via controller
//                             final categories = _controller.kategoriList;

//                             // 💡 PENJAGA ANTI-CRASH
//                             // Pastikan _selectedCategoryId benar-benar eksis di database lokal sebelum dipasang ke Form
//                             bool isValueValid = categories.any(
//                               (kat) => kat['id'] == _selectedCategoryId,
//                             );
//                             int? safeCategoryId = isValueValid
//                                 ? _selectedCategoryId
//                                 : null;

//                             return DropdownButtonFormField<int>(
//                               value: categories.isEmpty ? null : safeCategoryId,
//                               dropdownColor: cardColor,
//                               style: TextStyle(
//                                 color: colorScheme.onSurface,
//                                 fontSize: 14,
//                                 fontWeight: FontWeight.bold,
//                               ),
//                               icon: Icon(
//                                 Icons.keyboard_arrow_down,
//                                 color: colorScheme.onSurfaceVariant,
//                               ),
//                               decoration: _inputDecoration(
//                                 categories.isEmpty
//                                     ? "Memuat kategori..."
//                                     : "-- Pilih kategori --",
//                                 colorScheme,
//                               ),
//                               // 💡 Menampilkan seluruh kategori dari database
//                               items: categories.isEmpty
//                                   ? [
//                                       const DropdownMenuItem<int>(
//                                         value: null,
//                                         child: Text("Memuat..."),
//                                       ),
//                                     ]
//                                   : categories.map((kat) {
//                                       return DropdownMenuItem<int>(
//                                         value: kat['id'] as int,
//                                         child: Text(kat['name'] ?? ''),
//                                       );
//                                     }).toList(),
//                               onChanged: categories.isEmpty
//                                   ? null // Matikan klik saat data belum masuk
//                                   : (val) {
//                                       setState(() {
//                                         _selectedCategoryId = val;
//                                       });
//                                     },
//                               validator: (val) =>
//                                   val == null ? 'Kategori wajib dipilih' : null,
//                             );
//                           },
//                         ),
//                         const SizedBox(height: 16),

//                         // HARGA JUAL & SATUAN
//                         Row(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Expanded(
//                               flex: 3,
//                               child: Column(
//                                 crossAxisAlignment: CrossAxisAlignment.start,
//                                 children: [
//                                   _buildLabel(
//                                     "HARGA JUAL",
//                                     isRequired: true,
//                                     colorScheme: colorScheme,
//                                   ),
//                                   TextFormField(
//                                     controller: _hargaJualController,
//                                     keyboardType: TextInputType.number,
//                                     style: TextStyle(
//                                       color: colorScheme.onSurface,
//                                       fontSize: 14,
//                                     ),
//                                     decoration: _inputDecoration(
//                                       "Rp 0",
//                                       colorScheme,
//                                     ),
//                                     validator: (val) =>
//                                         val == null || val.isEmpty
//                                         ? 'Wajib diisi'
//                                         : null,
//                                   ),
//                                 ],
//                               ),
//                             ),
//                             const SizedBox(width: 12),
//                             Expanded(
//                               flex: 2,
//                               child: Column(
//                                 crossAxisAlignment: CrossAxisAlignment.start,
//                                 children: [
//                                   _buildLabel(
//                                     "SATUAN",
//                                     isRequired: true,
//                                     colorScheme: colorScheme,
//                                   ),
//                                   DropdownButtonFormField<String>(
//                                     value: _selectedSatuan,
//                                     dropdownColor: cardColor,
//                                     style: TextStyle(
//                                       color: colorScheme.onSurface,
//                                       fontSize: 14,
//                                       fontWeight: FontWeight.bold,
//                                     ),
//                                     icon: Icon(
//                                       Icons.keyboard_arrow_down,
//                                       color: colorScheme.onSurfaceVariant,
//                                     ),
//                                     decoration: _inputDecoration(
//                                       "",
//                                       colorScheme,
//                                     ),
//                                     items: _satuanList.map((String val) {
//                                       return DropdownMenuItem(
//                                         value: val,
//                                         child: Text(val),
//                                       );
//                                     }).toList(),
//                                     onChanged: (val) =>
//                                         setState(() => _selectedSatuan = val!),
//                                   ),
//                                 ],
//                               ),
//                             ),
//                           ],
//                         ),
//                         const SizedBox(height: 16),

//                         // BARCODE
//                         _buildLabel(
//                           "BARCODE",
//                           subtitle: "(OPSIONAL)",
//                           colorScheme: colorScheme,
//                         ),
//                         TextFormField(
//                           controller: _barcodeController,
//                           readOnly: isLocked, // Kunci jika pilih FMCG
//                           style: TextStyle(
//                             color: isLocked
//                                 ? colorScheme.onSurfaceVariant
//                                 : colorScheme.onSurface,
//                             fontSize: 14,
//                           ),
//                           decoration: _inputDecoration(
//                             "Kosongkan jika tidak ada",
//                             colorScheme,
//                             isLocked: isLocked,
//                             suffixIcon: isLocked
//                                 ? Icon(
//                                     Icons.lock,
//                                     color: colorScheme.onSurfaceVariant,
//                                     size: 18,
//                                   )
//                                 : null,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                   const SizedBox(height: 16),

//                   // ==========================================
//                   // KARTU 2: STOK AWAL
//                   // ==========================================
//                   Container(
//                     padding: const EdgeInsets.all(16),
//                     decoration: BoxDecoration(
//                       color: cardColor,
//                       borderRadius: BorderRadius.circular(12),
//                       border: Border.all(
//                         color: colorScheme.outlineVariant.withOpacity(0.5),
//                       ),
//                     ),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         _buildSectionTitle("STOK AWAL", colorScheme),
//                         const SizedBox(height: 12),
//                         Row(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Expanded(
//                               child: Column(
//                                 crossAxisAlignment: CrossAxisAlignment.start,
//                                 children: [
//                                   _buildLabel(
//                                     "JUMLAH",
//                                     isRequired: true,
//                                     colorScheme: colorScheme,
//                                   ),
//                                   TextFormField(
//                                     controller: _jumlahStokController,
//                                     keyboardType: TextInputType.number,
//                                     style: TextStyle(
//                                       color: colorScheme.onSurface,
//                                       fontSize: 14,
//                                     ),
//                                     decoration: _inputDecoration(
//                                       "0",
//                                       colorScheme,
//                                     ),
//                                     validator: (val) =>
//                                         val == null || val.isEmpty
//                                         ? 'Wajib diisi'
//                                         : null,
//                                   ),
//                                 ],
//                               ),
//                             ),
//                             const SizedBox(width: 12),
//                             Expanded(
//                               child: Column(
//                                 crossAxisAlignment: CrossAxisAlignment.start,
//                                 children: [
//                                   _buildLabel(
//                                     "HARGA MODAL",
//                                     isRequired: true,
//                                     colorScheme: colorScheme,
//                                   ),
//                                   TextFormField(
//                                     controller: _hargaModalController,
//                                     keyboardType: TextInputType.number,
//                                     style: TextStyle(
//                                       color: colorScheme.onSurface,
//                                       fontSize: 14,
//                                     ),
//                                     decoration: _inputDecoration(
//                                       "Rp 0",
//                                       colorScheme,
//                                     ),
//                                     validator: (val) {
//                                       final stok =
//                                           double.tryParse(
//                                             _jumlahStokController.text,
//                                           ) ??
//                                           0.0;
//                                       if (stok > 0 &&
//                                           (val == null || val.isEmpty)) {
//                                         return 'Wajib diisi';
//                                       }
//                                       return null;
//                                     },
//                                   ),
//                                 ],
//                               ),
//                             ),
//                           ],
//                         ),
//                       ],
//                     ),
//                   ),
//                   const SizedBox(height: 24),

//                   // ==========================================
//                   // FOOTER ACTIONS
//                   // ==========================================
//                   OutlinedButton(
//                     onPressed: () {
//                       Navigator.push(
//                         context,
//                         MaterialPageRoute(
//                           builder: (context) => const TambahJasaScreen(),
//                         ),
//                       );
//                     },
//                     style: OutlinedButton.styleFrom(
//                       padding: const EdgeInsets.symmetric(vertical: 16),
//                       side: BorderSide(
//                         color: colorScheme.outlineVariant.withOpacity(0.5),
//                       ),
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(8),
//                       ),
//                     ),
//                     child: Text(
//                       "+ Tambah layanan jasa sebagai gantinya",
//                       style: TextStyle(
//                         color: colorScheme.onSurface,
//                         fontSize: 14,
//                         fontWeight: FontWeight.bold,
//                         decoration: TextDecoration.underline,
//                         decorationColor: colorScheme.onSurface,
//                       ),
//                     ),
//                   ),
//                   const SizedBox(height: 12),
//                   ElevatedButton(
//                     onPressed: _prosesSimpanProduk,
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: const Color(0xFF1A1A1A),
//                       foregroundColor: colorScheme.onSurface,
//                       padding: const EdgeInsets.symmetric(vertical: 16),
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(8),
//                         side: BorderSide(
//                           color: colorScheme.outlineVariant.withOpacity(0.3),
//                         ),
//                       ),
//                       elevation: 0,
//                     ),
//                     child: const Text(
//                       "Simpan Produk",
//                       style: TextStyle(
//                         fontSize: 15,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                   ),
//                   const SizedBox(height: 24),
//                 ],
//               ),
//             ),
//           ),
//         );
//       },
//     );
//   }

//   // --- WIDGET BUILDER HELPERS ---

//   Widget _buildSectionTitle(String title, ColorScheme colorScheme) {
//     return Text(
//       title,
//       style: TextStyle(
//         color: colorScheme.onSurfaceVariant,
//         fontSize: 12,
//         fontWeight: FontWeight.bold,
//         letterSpacing: 0.5,
//       ),
//     );
//   }

//   Widget _buildLabel(
//     String title, {
//     bool isRequired = false,
//     String? subtitle,
//     required ColorScheme colorScheme,
//   }) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 6.0),
//       child: RichText(
//         text: TextSpan(
//           text: title,
//           style: TextStyle(
//             color: colorScheme.onSurfaceVariant,
//             fontSize: 11,
//             fontWeight: FontWeight.bold,
//             letterSpacing: 0.5,
//           ),
//           children: [
//             if (subtitle != null)
//               TextSpan(
//                 text: " $subtitle",
//                 style: TextStyle(
//                   fontWeight: FontWeight.normal,
//                   color: colorScheme.onSurfaceVariant.withOpacity(0.7),
//                 ),
//               ),
//             if (isRequired)
//               const TextSpan(
//                 text: ' *',
//                 style: TextStyle(color: Colors.redAccent, fontSize: 14),
//               ),
//           ],
//         ),
//       ),
//     );
//   }

//   InputDecoration _inputDecoration(
//     String hint,
//     ColorScheme colorScheme, {
//     Widget? suffixIcon,
//     bool isLocked = false,
//   }) {
//     return InputDecoration(
//       hintText: hint,
//       hintStyle: TextStyle(
//         color: colorScheme.onSurfaceVariant.withOpacity(0.4),
//         fontSize: 14,
//       ),
//       filled: true,
//       fillColor: isLocked
//           ? colorScheme.surface.withOpacity(0.5)
//           : colorScheme.surface, // Warna beda jika terkunci
//       contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
//       isDense: true,
//       suffixIcon: suffixIcon,
//       border: OutlineInputBorder(
//         borderRadius: BorderRadius.circular(8),
//         borderSide: BorderSide(
//           color: colorScheme.outlineVariant.withOpacity(0.4),
//         ),
//       ),
//       enabledBorder: OutlineInputBorder(
//         borderRadius: BorderRadius.circular(8),
//         borderSide: BorderSide(
//           color: colorScheme.outlineVariant.withOpacity(0.4),
//         ),
//       ),
//       focusedBorder: OutlineInputBorder(
//         borderRadius: BorderRadius.circular(8),
//         borderSide: BorderSide(
//           color: isLocked
//               ? colorScheme.outlineVariant.withOpacity(0.4)
//               : colorScheme.primary,
//         ),
//       ),
//       errorBorder: OutlineInputBorder(
//         borderRadius: BorderRadius.circular(8),
//         borderSide: const BorderSide(color: Colors.redAccent),
//       ),
//     );
//   }

//   /// Membuat teks dengan highlight kuning ala pencarian Google
//   Widget _buildHighlightedText(
//     String text,
//     String keyword,
//     ColorScheme colorScheme,
//   ) {
//     if (keyword.isEmpty)
//       return Text(
//         text,
//         style: TextStyle(
//           color: colorScheme.onSurface,
//           fontSize: 14,
//           fontWeight: FontWeight.bold,
//         ),
//       );

//     final lowerText = text.toLowerCase();
//     final lowerKeyword = keyword.toLowerCase();
//     int startIndex = 0;
//     List<TextSpan> spans = [];

//     while (true) {
//       final index = lowerText.indexOf(lowerKeyword, startIndex);
//       if (index == -1) {
//         spans.add(
//           TextSpan(
//             text: text.substring(startIndex),
//             style: TextStyle(
//               color: colorScheme.onSurface,
//               fontSize: 14,
//               fontWeight: FontWeight.bold,
//             ),
//           ),
//         );
//         break;
//       }
//       if (index > startIndex) {
//         spans.add(
//           TextSpan(
//             text: text.substring(startIndex, index),
//             style: TextStyle(
//               color: colorScheme.onSurface,
//               fontSize: 14,
//               fontWeight: FontWeight.bold,
//             ),
//           ),
//         );
//       }
//       spans.add(
//         TextSpan(
//           text: text.substring(index, index + keyword.length),
//           style: TextStyle(
//             color: Colors.yellowAccent, // Highlight kuning
//             backgroundColor: Colors.yellow.withOpacity(0.2),
//             fontSize: 14,
//             fontWeight: FontWeight.bold,
//           ),
//         ),
//       );
//       startIndex = index + keyword.length;
//     }

//     return RichText(text: TextSpan(children: spans));
//   }
// }
