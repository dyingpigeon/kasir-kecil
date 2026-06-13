import 'package:flutter/material.dart';

class TambahBatchScreen extends StatefulWidget {
  final String productName;
  final int currentStock;
  final int activeBatches;
  final dynamic lastModalPrice;

  const TambahBatchScreen({
    super.key,
    required this.productName,
    required this.currentStock,
    required this.activeBatches,
    required this.lastModalPrice,
  });

  @override
  State<TambahBatchScreen> createState() => _TambahBatchScreenState();
}

class _TambahBatchScreenState extends State<TambahBatchScreen> {
  final TextEditingController _jumlahController = TextEditingController();
  final TextEditingController _modalController = TextEditingController();
  final TextEditingController _tanggalController = TextEditingController(
    text: "29 Mei 2026",
  );
  final TextEditingController _catatanController = TextEditingController();

  int _totalStockPreview = 0;

  @override
  void initState() {
    super.initState();
    _totalStockPreview = widget.currentStock;
  }

  @override
  void dispose() {
    _jumlahController.dispose();
    _modalController.dispose();
    _tanggalController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  void _hitungTotalStokBaru(String value) {
    final intInput = int.tryParse(value) ?? 0;
    setState(() {
      _totalStockPreview = widget.currentStock + intInput;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final backgroundColor = colorScheme.surface;
    final cardColor = colorScheme.surfaceContainerHighest;
    final inputBgColor = colorScheme.surfaceContainerHigh;
    final primaryColor = colorScheme.primary;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, size: 16, color: colorScheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Tambah Batch Restock",
          style: TextStyle(
            fontSize: 16, 
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        centerTitle: true,
      ),
      
      // 💡 KUNCI UTAMA: Gunakan Column sebagai struktur induk utama body Scaffold
      body: Column(
        children: [
          
          // 1. AREA FORM INPUT (Bisa Di-scroll jika keyboard muncul atau layar pendek)
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ==========================================
                  // HEADER INFO PRODUK
                  // ==========================================
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.12), 
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.green.withOpacity(0.25)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.ramen_dining,
                            color: Colors.orangeAccent,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.productName,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                "Stok saat ini: ${widget.currentStock} pcs (${widget.activeBatches} batch aktif)",
                                style: TextStyle(
                                  color: colorScheme.onSurfaceVariant,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ==========================================
                  // FORM INPUT CONTAINER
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
                        _buildLabel("JUMLAH MASUK *", colorScheme),
                        Row(
                          children: [
                            SizedBox(
                              width: 90,
                              child: _buildTextField(
                                controller: _jumlahController,
                                hint: "24",
                                keyboardType: TextInputType.number,
                                bgColor: inputBgColor,
                                colorScheme: colorScheme,
                                onChanged: _hitungTotalStokBaru,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              "pcs  → total $_totalStockPreview pcs",
                              style: TextStyle(
                                color: colorScheme.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _buildLabel("HARGA MODAL PER PCS *", colorScheme),
                        Row(
                          children: [
                            Expanded(
                              child: _buildTextField(
                                controller: _modalController,
                                hint: "Rp 0",
                                keyboardType: TextInputType.number,
                                bgColor: inputBgColor,
                                colorScheme: colorScheme,
                              ),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton(
                              onPressed: () {
                                setState(() {
                                  _modalController.text = widget.lastModalPrice.toString().replaceAll("Rp ", "");
                                });
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: inputBgColor,
                                foregroundColor: colorScheme.onSurface,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6),
                                  side: BorderSide(color: colorScheme.outlineVariant),
                                ),
                                elevation: 0,
                              ),
                              child: Text(
                                "= Sama (${widget.lastModalPrice})",
                                style: TextStyle(fontSize: 11, color: colorScheme.onSurface),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _buildLabel("TANGGAL MASUK", colorScheme),
                        _buildTextField(
                          controller: _tanggalController,
                          hint: "Pilih tanggal",
                          bgColor: inputBgColor,
                          colorScheme: colorScheme,
                        ),
                        const SizedBox(height: 14),
                        _buildLabel("CATATAN / NO. FAKTUR", colorScheme),
                        _buildTextField(
                          controller: _catatanController,
                          hint: "opsional",
                          bgColor: inputBgColor,
                          colorScheme: colorScheme,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ==========================================
                  // KOTAK INFORMASI / EDUKASI FIFO
                  // ==========================================
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colorScheme.secondaryContainer.withOpacity(0.2), 
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: colorScheme.secondary.withOpacity(0.3)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline, color: colorScheme.secondary, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "Batch ini akan masuk antrian FIFO paling akhir. Stok lama (${widget.currentStock} pcs) akan habis duluan sebelum batch ini dipotong.",
                            style: TextStyle(
                              color: colorScheme.onSecondaryContainer,
                              fontSize: 11,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 2. 💡 AREA TOMBOL AKSI UTAMA (Di luar ScrollView agar nempel di bawah terus)
          Padding(
            padding: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 16.0, top: 8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ElevatedButton(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: colorScheme.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    "Simpan batch baru",
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: colorScheme.outlineVariant),
                    ),
                  ),
                  child: Text(
                    "Batal",
                    style: TextStyle(
                      color: colorScheme.onSurface,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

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

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    required Color bgColor,
    required ColorScheme colorScheme,
    Function(String)? onChanged,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      onChanged: onChanged,
      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: colorScheme.onSurface), // 💡 Input teks perkecil ke 13
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: colorScheme.onSurfaceVariant.withOpacity(0.4), fontSize: 13), // 💡 Hint teks perkecil ke 13
        filled: true,
        fillColor: bgColor,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 10, // 💡 Rampingkan form padding dari 14 ke 10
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