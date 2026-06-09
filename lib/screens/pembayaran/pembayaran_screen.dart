import 'package:flutter/material.dart';
import 'package:kasir_kecil/controllers/kasir_controller.dart';

class PembayaranScreen extends StatefulWidget {
  final KasirController controller;

  const PembayaranScreen({super.key, required this.controller});

  @override
  State<PembayaranScreen> createState() => _PembayaranScreenState();
}

class _PembayaranScreenState extends State<PembayaranScreen> {
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text("Finalisasi Pembayaran")),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.controller,
          builder: (context, child) {
            // Simpan ke variabel lokal agar mudah dipakai di UI
            final bool isCukup = widget.controller.isUangCukup;
            final String formatKembalian = widget.controller.kembalian
                .toStringAsFixed(0);

            return Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // TOTAL TAGIHAN
                  Center(
                    child: Text(
                      "Rp ${widget.controller.totalBelanja.toStringAsFixed(0)}",
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                  const Divider(height: 40),

                  // UANG DITERIMA & KEMBALIAN
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Uang Diterima:",
                        style: TextStyle(fontSize: 16),
                      ),
                      Text(
                        "Rp ${widget.controller.uangDiterimaStr}",
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Kembalian:", style: TextStyle(fontSize: 16)),
                      Text(
                        "Rp $formatKembalian",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          // Merah jika belum cukup, Hijau jika sudah pas/lebih
                          color: isCukup ? Colors.green : colorScheme.error,
                        ),
                      ),
                    ],
                  ),

                  const Spacer(),

                  // TOMBOL QUICK FILL (Uang Pas)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () {
                        widget.controller.quickFillUangPas();
                        // Cheat: Isi otomatis uang diterima sama dengan total belanja
                        // (Kamu perlu menambahkan fungsi quickFillUangPas() di KasirController)
                        // Untuk sekarang kita akali dengan input satu per satu (Hanya contoh, lebih baik buat fungsinya)
                      },
                      icon: const Icon(Icons.bolt),
                      label: const Text("Uang Pas"),
                    ),
                  ),

                  // NUMPAD
                  _buildNumpadPembayaran(widget.controller, colorScheme),

                  const SizedBox(height: 24),

                  // TOMBOL PROSES (Otomatis Aktif/Mati)
                  ElevatedButton(
                    // 🔴 Tombol hanya bisa ditekan jika isCukup == true
                    onPressed: isCukup
                        ? () async {
                            String? invoice = await widget.controller
                                .simpanTransaksi();
                            if (invoice != null && context.mounted) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text("Transaksi $invoice Berhasil!"),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            } else if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    "Gagal memproses transaksi. Periksa kembali keranjang.",
                                  ),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        : null, // Jika isCukup false, tombol akan abu-abu (disabled)
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      // ... style lainnya
                    ),
                    child: Text(isCukup ? "PROSES BAYAR" : "UANG BELUM CUKUP"),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildNumpadPembayaran(
    KasirController controller,
    ColorScheme colorScheme,
  ) {
    // ... (Kode Numpad tetap sama seperti sebelumnya) ...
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
          onPressed: () => controller.updateUangDiterima(
            label,
          ), // 🔴 Pastikan ini memicu notifyListeners() di controller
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
