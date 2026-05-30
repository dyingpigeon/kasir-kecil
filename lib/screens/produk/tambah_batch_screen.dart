import 'package:flutter/material.dart';

class TambahBatchScreen extends StatefulWidget {
  final String productName;
  final int currentStock;
  final int activeBatches;
  final  lastModalPrice;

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
            "Tambah Batch Restock",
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
              // HEADER INFO PRODUK (KOTAK HIJAU LEMBUT)
              // ==========================================
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF1B2E1E), // Hijau gelap transparan
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.ramen_dining,
                        color: Colors.orangeAccent,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.productName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF81C784),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            "Stok saat ini: ${widget.currentStock} pcs (${widget.activeBatches} batch aktif)",
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.6),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ==========================================
              // FORM INPUT CONTAINER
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
                    // INPUT 1: JUMLAH MASUK
                    _buildLabel("JUMLAH MASUK *"),
                    Row(
                      children: [
                        SizedBox(
                          width: 100,
                          child: _buildTextField(
                            controller: _jumlahController,
                            hint: "24",
                            keyboardType: TextInputType.number,
                            bgColor: inputBgColor,
                            onChanged: _hitungTotalStokBaru,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          "pcs  → total $_totalStockPreview pcs",
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.4),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // INPUT 2: HARGA MODAL PER PCS
                    _buildLabel("HARGA MODAL PER PCS *"),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            controller: _modalController,
                            hint: "Rp 0",
                            keyboardType: TextInputType.number,
                            bgColor: inputBgColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _modalController.text = widget.lastModalPrice;
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: inputBgColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: const BorderSide(color: Colors.white10),
                            ),
                          ),
                          child: Text("= Sama (${widget.lastModalPrice})"),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // INPUT 3: TANGGAL MASUK
                    _buildLabel("TANGGAL MASUK"),
                    _buildTextField(
                      controller: _tanggalController,
                      hint: "Pilih tanggal",
                      bgColor: inputBgColor,
                    ),
                    const SizedBox(height: 16),

                    // INPUT 4: CATATAN / NO FAKTUR
                    _buildLabel("CATATAN / NO. FAKTUR"),
                    _buildTextField(
                      controller: _catatanController,
                      hint: "opsional",
                      bgColor: inputBgColor,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ==========================================
              // KOTAK INFORMASI / EDUKASI FIFO
              // ==========================================
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(
                    0xFF0D1E2D,
                  ), // Biru gelap transparan khas info box
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.withOpacity(0.2)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline,
                      color: Colors.blueAccent,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        "Batch ini akan masuk antrian FIFO paling akhir. Stok lama (${widget.currentStock} pcs) akan habis duluan sebelum batch ini dipotong.",
                        style: const TextStyle(
                          color: Color(0xFF90CAF9),
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ==========================================
              // ACTION BUTTONS (SIMPAN & BATAL)
              // ==========================================
              ElevatedButton(
                onPressed: () {
                  // LOGIKA SIMPAN BATCH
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
                  "Simpan batch baru",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: Colors.white10),
                  ),
                ),
                child: const Text(
                  "Batal",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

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

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    required Color bgColor,
    Function(String)? onChanged,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      onChanged: onChanged,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white24),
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
