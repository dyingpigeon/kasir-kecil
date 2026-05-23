import 'package:flutter/material.dart';
import 'package:kasir_kecil/controllers/kasir_controller.dart';

class PembayaranScreen extends StatefulWidget {
  final double totalTagihan;

  const PembayaranScreen({super.key, required this.totalTagihan});

  @override
  State<PembayaranScreen> createState() => _PembayaranScreenState();
}

class _PembayaranScreenState extends State<PembayaranScreen> {
  // Hubungkan dengan KasirController
  final KasirController _pembayaranController = KasirController();

  @override
  void initState() {
    super.initState();
    // Beritahu controller berapa total yang harus dibayar di layar ini
    _pembayaranController.setTotalTagihan(widget.totalTagihan);
  }

  @override
  void dispose() {
    _pembayaranController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Finalisasi Pembayaran"),
        backgroundColor: colorScheme.surface,
        elevation: 0,
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _pembayaranController,
          builder: (context, child) {
            return Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ==========================================
                  // INFORMASI TOTAL TAGIHAN
                  // ==========================================
                  Center(
                    child: Column(
                      children: [
                        Text(
                          "TOTAL TAGIHAN",
                          style: TextStyle(
                            fontSize: 14,
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Rp ${widget.totalTagihan}",
                          style: TextStyle(
                            fontSize: 40,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 40),

                  // ==========================================
                  // MONITOR INPUT UANG & KEMBALIAN
                  // ==========================================
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Uang Diterima:",
                        style: TextStyle(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        "Rp ${_pembayaranController.uangDiterimaStr}",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Kembalian:",
                        style: TextStyle(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        "Rp ${_pembayaranController.kembalian}",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: _pembayaranController.isUangCukup
                              ? Colors.green
                              : colorScheme.error,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),

                  // ==========================================
                  // NUMPAD KHUSUS INPUT UANG TUNAI (DUMB UI)
                  // ==========================================
                  // Memanfaatkan fungsi input dari controller
                  _buildNumpadPembayaran(_pembayaranController, colorScheme),
                  const SizedBox(height: 24),

                  // ==========================================
                  // TOMBOL EKSEKUSI FINAL
                  // ==========================================
                  ElevatedButton(
                    onPressed: _pembayaranController.isUangCukup
                        ? () {
                            // Jalankan fungsi simpan/cetak di controller
                            _pembayaranController.simpanDanCetakTransaksi(
                              context,
                            );
                          }
                        : null, // Tombol mati jika uang belum cukup
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      "PROSES BAYAR & CETAK STRUK",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // Widget pembantu Numpad internal (Bisa dipisah ke file sendiri nanti jika kepanjangan)
  Widget _buildNumpadPembayaran(
    KasirController controller,
    ColorScheme colorScheme,
  ) {
    final List<String> tombols = [
      "1",
      "2",
      "3",
      "4",
      "5",
      "6",
      "7",
      "8",
      "9",
      "000",
      "0",
      "⌫",
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 1.8,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: tombols.length,
      itemBuilder: (context, index) {
        final label = tombols[index];
        final isDelete = label == "⌫";
        return ElevatedButton(
          onPressed: () => controller.updateUangDiterima(label),
          style: ElevatedButton.styleFrom(
            backgroundColor: isDelete
                ? colorScheme.errorContainer
                : colorScheme.surfaceVariant,
            foregroundColor: isDelete
                ? colorScheme.onErrorContainer
                : colorScheme.onSurfaceVariant,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(
            label,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        );
      },
    );
  }
}
