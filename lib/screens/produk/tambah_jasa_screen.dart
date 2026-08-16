import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kasir_kecil/screens/produk/produk_list_screen.dart';
import 'package:kasir_kecil/controllers/produk_controller.dart';

class TambahJasaScreen extends StatefulWidget {
  const TambahJasaScreen({super.key});

  @override
  State<TambahJasaScreen> createState() => _TambahJasaScreenState();
}

class _TambahJasaScreenState extends State<TambahJasaScreen> {
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _hargaController = TextEditingController();
  final TextEditingController _catatanController = TextEditingController();

  bool _isSubmitting = false;

  final List<String> _contohJasa = [
    "Fotokopi A4",
    "Jilid spiral",
    "Laminating",
    "Cetak foto",
  ];

  @override
  void dispose() {
    _namaController.dispose();
    _hargaController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  // Future<void> _simpanJasa() async {
  //   final nama = _namaController.text.trim();
  //   final hargaText = _hargaController.text.trim();
  //   final catatan = _catatanController.text.trim();

  //   // 1. Validasi Input
  //   if (nama.isEmpty) {
  //     _showSnackBar("Nama layanan jasa wajib diisi!", isError: true);
  //     return;
  //   }

  //   if (hargaText.isEmpty) {
  //     _showSnackBar("Harga jual wajib diisi!", isError: true);
  //     return;
  //   }

  //   final double? harga = double.tryParse(hargaText);
  //   if (harga == null || harga < 0) {
  //     _showSnackBar("Format harga tidak valid!", isError: true);
  //     return;
  //   }

  //   setState(() => _isSubmitting = true);

  //   try {
  //     // 2. Panggil method dari ProdukController
  //     await context.read<ProdukController>().tambahLayananJasa(
  //       name: nama,
  //       sellPrice: harga,
  //       catatanOpsional: catatan.isNotEmpty ? catatan : null,
  //     );

  //     if (!mounted) return;

  //     _showSnackBar("Berhasil menambahkan layanan jasa!");
  //     Navigator.pop(context); // Kembali ke halaman katalog/kasir
  //   } catch (e) {
  //     if (!mounted) return;
  //     _showSnackBar("Gagal menyimpan: $e", isError: true);
  //   } finally {
  //     if (mounted) {
  //       setState(() => _isSubmitting = false);
  //     }
  //   }
  // }

  Future<void> _simpanJasa() async {
    final nama = _namaController.text.trim();
    final hargaText = _hargaController.text.trim();
    final catatan = _catatanController.text.trim();

    // 1. Validasi Input
    if (nama.isEmpty) {
      _showSnackBar("Nama layanan jasa wajib diisi!", isError: true);
      return;
    }

    if (hargaText.isEmpty) {
      _showSnackBar("Harga jual wajib diisi!", isError: true);
      return;
    }

    final double? harga = double.tryParse(hargaText);
    if (harga == null || harga < 0) {
      _showSnackBar("Format harga tidak valid!", isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      // 2. Simpan via Controller
      await context.read<ProdukController>().tambahLayananJasa(
        name: nama,
        sellPrice: harga,
        catatanOpsional: catatan.isNotEmpty ? catatan : null,
      );

      if (!mounted) return;

      _showSnackBar("Berhasil menambahkan layanan jasa!");

      // 💡 3. GANTI NAVIGATOR POP DENGAN PUSH REPLACEMENT
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) =>
              const ProdukListScreen(), // Sesuaikan nama kelas screen Anda
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _showSnackBar("Gagal menyimpan: $e", isError: true);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            size: 18,
            color: colorScheme.onSurface,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Tambah Layanan Jasa",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Area form input (scrollable)
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ==========================================
                  // KOTAK INFORMASI / EDUKASI JASA
                  // ==========================================
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.secondaryContainer.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colorScheme.outline.withOpacity(0.2),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: colorScheme.onSecondaryContainer,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "Layanan jasa tidak punya stok fisik dan tidak masuk perhitungan FIFO. Cocok untuk: fotokopi, jilid, laminating, cetak dokumen.",
                            style: TextStyle(
                              color: colorScheme.onSecondaryContainer,
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ==========================================
                  // KONTENER FORM INPUT
                  // ==========================================
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colorScheme.outline.withOpacity(0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // INPUT 1: NAMA LAYANAN
                        _buildLabel(
                          "Nama Layanan",
                          isRequired: true,
                          colorScheme: colorScheme,
                        ),
                        const SizedBox(height: 4),
                        _buildTextField(
                          controller: _namaController,
                          hint: "mis. Fotokopi A4 Hitam Putih",
                          colorScheme: colorScheme,
                        ),
                        const SizedBox(height: 16),

                        // INPUT 2: HARGA JUAL
                        _buildLabel(
                          "Harga Jual",
                          isRequired: true,
                          colorScheme: colorScheme,
                        ),
                        const SizedBox(height: 4),
                        _buildTextField(
                          controller: _hargaController,
                          hint: "0",
                          keyboardType: TextInputType.number,
                          colorScheme: colorScheme,
                        ),
                        const SizedBox(height: 16),

                        // INPUT 3: CATATAN (OPSIONAL)
                        _buildLabel(
                          "Catatan",
                          subtitle: "(opsional)",
                          colorScheme: colorScheme,
                        ),
                        const SizedBox(height: 4),
                        _buildTextField(
                          controller: _catatanController,
                          hint: "mis. per lembar, kertas A4",
                          colorScheme: colorScheme,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ==========================================
                  // KOTAK REKOMENDASI / TAGS CONTOH JASA
                  // ==========================================
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colorScheme.outline.withOpacity(0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Contoh layanan jasa:",
                          style: TextStyle(
                            color: colorScheme.onSurface,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8.0,
                          runSpacing: 8.0,
                          children: _contohJasa.map((jasa) {
                            return InkWell(
                              onTap: () {
                                setState(() {
                                  _namaController.text = jasa;
                                });
                              },
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.surfaceContainerHighest
                                      .withOpacity(0.5),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: colorScheme.outline.withOpacity(0.3),
                                  ),
                                ),
                                child: Text(
                                  jasa,
                                  style: TextStyle(
                                    color: colorScheme.onSurface,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Area tombol sticky bawah
          Padding(
            padding: const EdgeInsets.only(
              left: 16.0,
              right: 16.0,
              bottom: 16.0,
              top: 8.0,
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _simpanJasa,
                style: ElevatedButton.styleFrom(
                  backgroundColor: colorScheme.primary,
                  foregroundColor: colorScheme.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                child: _isSubmitting
                    ? SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colorScheme.onPrimary,
                        ),
                      )
                    : const Text(
                        "Simpan layanan jasa",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // FUNGSI PEMBANTU: LABEL INPUT
  Widget _buildLabel(
    String title, {
    bool isRequired = false,
    String? subtitle,
    required ColorScheme colorScheme,
  }) {
    return RichText(
      text: TextSpan(
        text: title,
        style: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        children: [
          if (subtitle != null)
            TextSpan(
              text: " $subtitle",
              style: TextStyle(
                fontWeight: FontWeight.normal,
                color: colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          if (isRequired)
            TextSpan(
              text: ' *',
              style: TextStyle(color: colorScheme.error, fontSize: 14),
            ),
        ],
      ),
    );
  }

  // FUNGSI PEMBANTU: TEXTFIELD KUSTOM
  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    required ColorScheme colorScheme,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: colorScheme.onSurface,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          color: colorScheme.onSurfaceVariant.withOpacity(0.5),
          fontSize: 14,
        ),
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest.withOpacity(0.3),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colorScheme.outline.withOpacity(0.2)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colorScheme.outline.withOpacity(0.2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
      ),
    );
  }
}
