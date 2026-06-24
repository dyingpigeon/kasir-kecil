import 'package:flutter/material.dart';

class EditProdukScreen extends StatefulWidget {
  final Map<String, dynamic> produk;

  const EditProdukScreen({super.key, required this.produk});

  @override
  State<EditProdukScreen> createState() => _EditProdukScreenState();
}

class _EditProdukScreenState extends State<EditProdukScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controller untuk form fields
  late TextEditingController _namaController;
  late TextEditingController _hargaJualController;
  late TextEditingController _barcodeController;

  String _selectedKategori = 'Makanan & Minuman';
  String _selectedSatuan = 'pcs';
  bool _isFmcg = false;

  // Mock list data untuk dropdown (bisa disesuaikan dengan controller kamu)
  final List<String> _listKategori = [
    'Makanan & Minuman',
    'Kebersihan',
    'Pakaian',
    'Lainnya',
  ];
  final List<String> _listSatuan = ['pcs', 'pack', 'renceng', 'botol'];

  @override
  void initState() {
    super.initState();

    // Membaca status awal dari data produk yang dioper
    _isFmcg =
        widget.produk['is_prepopulated'] == 1 ||
        widget.produk['is_fmcg'] == true;

    _namaController = TextEditingController(text: widget.produk['name'] ?? '');
    _hargaJualController = TextEditingController(
      text: (widget.produk['sell_price'] as num?)?.toStringAsFixed(0) ?? '0',
    );
    _barcodeController = TextEditingController(
      text: widget.produk['barcode'] ?? '',
    );

    if (_listKategori.contains(widget.produk['category_name'])) {
      _selectedKategori = widget.produk['category_name'];
    }
    if (_listSatuan.contains(widget.produk['unit'])) {
      _selectedSatuan = widget.produk['unit'];
    }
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
                  // 🔵 1. BANNER INFORMASI DATA FMCG (Hanya muncul jika produk FMCG)
                  if (_isFmcg) ...[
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
                  ],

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
                          readOnly: _isFmcg, // Terkunci jika FMCG
                          decoration: _buildInputDecoration(
                            hint: "Masukkan nama produk",
                            isLocked: _isFmcg,
                            colorScheme: colorScheme,
                            suffixText: _isFmcg
                                ? "Terkunci — dari database FMCG"
                                : null,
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
                          onChanged: _isFmcg
                              ? null
                              : (newValue) {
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
                            if (!_isFmcg)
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
                        if (_isFmcg) ...[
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
                      "Hapus produk ini",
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

  void _simpanPerubahan() {
    if (_formKey.currentState!.validate()) {
      // Tempelkan map callback/fungsi update kamu di sini
      Navigator.pop(context);
    }
  }

  void _hapusProduk() {
    // Tempelkan dialog konfirmasi hapus kamu di sini
  }
}
