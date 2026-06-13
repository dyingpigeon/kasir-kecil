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
    final colorScheme = Theme.of(context).colorScheme;

    final backgroundColor = colorScheme.surface;
    final cardColor = colorScheme.surfaceContainerHighest;
    final inputBgColor = colorScheme.surfaceContainerHigh;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            size: 16,
            color: colorScheme.onSurface,
          ), // 💡 Perkecil back icon
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Tambah Layanan Jasa",
          style: TextStyle(
            fontSize: 16, // 💡 Perkecil dari 18 ke 16
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        centerTitle: true,
      ),

      // 💡 KUNCI 1: Gunakan Column induk untuk memisahkan area scroll dengan area tombol bawah
      body: Column(
        children: [
          // 2. AREA FORM INPUT (Dapat di-scroll secara independen)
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
                    padding: const EdgeInsets.all(10), // 💡 Rampingkan padding
                    decoration: BoxDecoration(
                      color: colorScheme.secondaryContainer.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: colorScheme.secondary.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: colorScheme.secondary,
                          size: 16, // 💡 Perkecil ukuran icon info
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "Layanan jasa tidak punya stok fisik dan tidak masuk perhitungan FIFO. Cocok untuk: fotokopi, jilid, laminating, cetak dokumen.",
                            style: TextStyle(
                              color: colorScheme.onSecondaryContainer,
                              fontSize: 11, // 💡 Perkecil dari 13 ke 11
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
                    padding: const EdgeInsets.all(14), // 💡 Rampingkan padding
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // INPUT 1: NAMA LAYANAN
                        _buildLabel("NAMA LAYANAN *", colorScheme),
                        _buildTextField(
                          controller: _namaController,
                          hint: "mis. Fotokopi A4 Hitam Putih",
                          bgColor: inputBgColor,
                          colorScheme: colorScheme,
                        ),
                        const SizedBox(height: 14),

                        // INPUT 2: HARGA JUAL
                        _buildLabel("HARGA JUAL *", colorScheme),
                        _buildTextField(
                          controller: _hargaController,
                          hint: "Rp 0",
                          keyboardType: TextInputType.number,
                          bgColor: inputBgColor,
                          colorScheme: colorScheme,
                        ),
                        const SizedBox(height: 14),

                        // INPUT 3: CATATAN (OPSIONAL)
                        _buildLabel("CATATAN (OPSIONAL)", colorScheme),
                        _buildTextField(
                          controller: _catatanController,
                          hint: "mis. per lembar, kertas A4",
                          bgColor: inputBgColor,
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
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Contoh layanan jasa:",
                          style: TextStyle(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 12, // 💡 Perkecil dari 13 ke 12
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6.0, // Rampingkan jarak antar chip
                          runSpacing: 6.0,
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
                                  horizontal: 10,
                                  vertical: 6, // 💡 Rampingkan padding tag chip
                                ),
                                decoration: BoxDecoration(
                                  color: inputBgColor,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: colorScheme.outlineVariant,
                                  ),
                                ),
                                child: Text(
                                  jasa,
                                  style: TextStyle(
                                    color: colorScheme.onSurfaceVariant,
                                    fontSize: 11, // 💡 Perkecil dari 13 ke 11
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

          // 3. 💡 AREA TOMBOL STICKY BAWAH (Nempel terus di dasar layar, terisolasi dari scroll)
          Padding(
            padding: const EdgeInsets.only(
              left: 16.0,
              right: 16.0,
              bottom: 16.0,
              top: 8.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ElevatedButton(
                  onPressed: () {
                    // TODO: Validasi & simpan data layanan jasa ke DB/Controller
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: colorScheme.onPrimary,
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                    ), // 💡 Rampingkan tinggi tombol
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    "Simpan layanan jasa",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ), // 💡 Perkecil dari 16 ke 14
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // FUNGSI PEMBANTU: LABEL INPUT
  Widget _buildLabel(String text, ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Text(
        text,
        style: TextStyle(
          color: colorScheme.onSurfaceVariant,
          fontSize: 10, // 💡 Perkecil label kapital dari 12 ke 10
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
    required ColorScheme colorScheme,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: colorScheme.onSurface,
      ), // 💡 Teks input dikecilkan ke 13
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          color: colorScheme.onSurfaceVariant.withOpacity(0.4),
          fontWeight: FontWeight.normal,
          fontSize: 13, // 💡 Hint dikecilkan ke 13
        ),
        filled: true,
        fillColor: bgColor,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical:
              10, // 💡 Ketebalan form dikurangi dari 14 ke 10 agar ramping
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
      ),
    );
  }
}
