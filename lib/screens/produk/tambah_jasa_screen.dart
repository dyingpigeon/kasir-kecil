import 'package:flutter/material.dart';

class TambahJasaScreen extends StatefulWidget {
  const TambahJasaScreen({super.key});

  @override
  State<TambahJasaScreen> createState() => _TambahJasaScreenState();
}

class _TambahJasaScreenState extends State<TambahJasaScreen> {
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _hargaController = TextEditingController();
  final TextEditingController _catatanController = TextEditingController();

  // List contoh layanan untuk bagian tags cepat di bawah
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

  @override
  Widget build(BuildContext context) {
    final backgroundColor = const Color(0xFF121216);
    final cardColor = const Color(0xFF1E1E24);
    final inputBgColor = const Color(0xFF2A2A32);
    final theme = ThemeData.dark();

    return Theme(
      data: theme,
      child: Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          backgroundColor: backgroundColor,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 18),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            "Tambah Layanan Jasa",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ==========================================
              // KOTAK INFORMASI / EDUKASI JASA (BIRU MUDA LEMBUT)
              // ==========================================
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(
                    0xFF0D1E2D,
                  ), // Biru gelap transparan khas Padeharang
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.withOpacity(0.2)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.blueAccent,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        "Layanan jasa tidak punya stok fisik dan tidak masuk perhitungan FIFO. Cocok untuk: fotokopi, jilid, laminating, cetak dokumen.",
                        style: TextStyle(
                          color: Color(0xFF90CAF9),
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ==========================================
              // KONTENER FORM INPUT
              // ==========================================
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // INPUT 1: NAMA LAYANAN
                    _buildLabel("NAMA LAYANAN *"),
                    _buildTextField(
                      controller: _namaController,
                      hint: "mis. Fotokopi A4 Hitam Putih",
                      bgColor: inputBgColor,
                    ),
                    const SizedBox(height: 16),

                    // INPUT 2: HARGA JUAL
                    _buildLabel("HARGA JUAL *"),
                    _buildTextField(
                      controller: _hargaController,
                      hint: "Rp 0",
                      keyboardType: TextInputType.number,
                      bgColor: inputBgColor,
                    ),
                    const SizedBox(height: 16),

                    // INPUT 3: CATATAN (OPSIONAL)
                    _buildLabel("CATATAN (OPSIONAL)"),
                    _buildTextField(
                      controller: _catatanController,
                      hint: "mis. per lembar, kertas A4",
                      bgColor: inputBgColor,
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
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Contoh layanan jasa:",
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8.0, // Jarak horizontal antar tags
                      runSpacing:
                          8.0, // Jarak vertikal jika baris meluber ke bawah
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
                              color: inputBgColor,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.white10),
                            ),
                            child: Text(
                              jasa,
                              style: const TextStyle(
                                color: Colors.white70,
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
              const SizedBox(height: 24),

              // ==========================================
              // TOMBOL AKSI UTAMA (SIMPAN)
              // ==========================================
              ElevatedButton(
                onPressed: () {
                  // TODO: Validasi & simpan data layanan jasa ke DB/Controller
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  "Simpan layanan jasa",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // FUNGSI PEMBANTU: LABEL INPUT
  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.grey,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  // FUNGSI PEMBANTU: TEXTFIELD KUSTOM
  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    required Color bgColor,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          color: Colors.white24,
          fontWeight: FontWeight.normal,
        ),
        filled: true,
        fillColor: bgColor,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.white10),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.green, width: 1),
        ),
      ),
    );
  }
}
