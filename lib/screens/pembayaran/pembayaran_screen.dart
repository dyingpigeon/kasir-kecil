import 'package:flutter/material.dart';
import 'package:kasir_kecil/controllers/kasir_controller.dart';
import 'package:kasir_kecil/screens/pembayaran/transaksi_berhasil_screen.dart';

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
            final bool isCukup = widget.controller.isUangCukup;
            final String formatKembalian = widget.controller.kembalian
                .toStringAsFixed(0);
            final listKeranjang = widget.controller.keranjang;

            return Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 20.0,
                vertical: 16.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. ZONA SCROLL: ITEM KERANJANG
                  const Text(
                    "Item yang Dibeli",
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: colorScheme.outlineVariant.withOpacity(0.5),
                        ),
                      ),
                      child: listKeranjang.isEmpty
                          ? const Center(child: Text("Keranjang kosong"))
                          : ListView.separated(
                              shrinkWrap: true,
                              itemCount: listKeranjang.length,
                              separatorBuilder: (context, idx) =>
                                  const Divider(height: 16),
                              itemBuilder: (context, idx) {
                                final item = listKeranjang[idx];
                                final int qtyInt = (item['qty'] as num).toInt();
                                return Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item['product_name'] ?? "Unknown",
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w500,
                                              fontSize: 14,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          Text(
                                            "$qtyInt x Rp ${(item['sell_price'] as num).toStringAsFixed(0)}",
                                            style: TextStyle(
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      "Rp ${(item['subtotal'] as num).toStringAsFixed(0)}",
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 2. ZONA PANEL NOTA TAGIHAN
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest.withOpacity(
                        0.4,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Total Tagihan",
                              style: TextStyle(
                                fontSize: 14,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              "Rp ${widget.controller.totalBelanja.toStringAsFixed(0)}",
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8.0),
                          child: Divider(height: 1),
                        ),

                        // BARIS UANG DITERIMA & TOMBOL RESET TRASH
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              "Uang Diterima:",
                              style: TextStyle(fontSize: 14),
                            ),
                            Row(
                              children: [
                                Text(
                                  "Rp ${widget.controller.uangDiterimaStr}",
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                // 💡 DUMB ACTION: Panggil fungsi clear dari controller langsung
                                IconButton(
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  onPressed: () =>
                                      widget.controller.clearInputUang(),
                                  icon: Icon(
                                    Icons.delete_sweep_outlined,
                                    color: colorScheme.error,
                                    size: 22,
                                  ),
                                  tooltip: "Reset Input Uang",
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              "Kembalian:",
                              style: TextStyle(fontSize: 14),
                            ),
                            Text(
                              "Rp $formatKembalian",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: isCukup
                                    ? Colors.green
                                    : colorScheme.error,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // QUICK ACTION: UANG PAS
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => widget.controller.quickFillUangPas(),
                      icon: const Icon(Icons.bolt, size: 16),
                      label: const Text(
                        "Uang Pas",
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ),

                  // 3. CHIPS PECAHAN UANG (PEMBERSIH SINTAKS: AMBIL DATA PASIF)
                  _buildQuickCashChips(widget.controller, colorScheme),
                  const SizedBox(height: 12),

                  // NUMPAD UTAMA DENGAN FILTER TOMBOL "C"
                  _buildNumpadPembayaran(widget.controller, colorScheme),

                  const SizedBox(height: 16),

                  // ELEVATED BUTTON PROSES FINAL
                  ElevatedButton(
                    onPressed: isCukup
                        ? () async {
                            // 1. Kunci data keranjang SEBELUM disimpan/direset ke dalam variabel lokal
                            // Ini mencegah datanya hilang karena proses async database
                            final listProdukSaatIni =
                                List<Map<String, dynamic>>.from(
                                  widget.controller.keranjang,
                                );
                            final totalBelanjaan =
                                widget.controller.totalBelanja;

                            // 💡 SESUAIKAN: Ganti properti di bawah ini dengan nama variabel input uang & kembalian yang ada di controllermu
                            final nominalBayar = widget
                                .controller
                                .uangDiterimaDouble; // Sementara jika pas, atau ganti ke variabel input uangmu
                            final nominalKembali = widget
                                .controller
                                .kembalian; // Ganti ke nama getter kembalian di controller-mu

                            // 2. Simpan transaksi ke database
                            String? invoice = await widget.controller
                                .simpanTransaksi();

                            if (invoice != null && context.mounted) {
                              // 3. Bungkus data menggunakan variabel lokal yang sudah kita kunci di atas
                              final Map<String, dynamic> dataUntukStruk = {
                                'invoice': invoice,
                                'total_belanja': totalBelanjaan,
                                'uang_diterima': nominalBayar,
                                'kembalian': nominalKembali,
                                'keranjang':
                                    listProdukSaatIni, // Oper data lokal aman
                              };

                              // 4. Reset isi keranjang utama
                              widget.controller.resetKeranjang();

                              // 5. Pindah halaman dengan aman
                              Navigator.pushAndRemoveUntil(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => TransaksiBerhasilScreen(
                                    dataTransaksi: dataUntukStruk,
                                  ),
                                ),
                                (route) => route.isFirst,
                              );
                            } else if (context.mounted) {
                              // ... ScaffoldMessenger Gagal ...
                            }
                          }
                        : null, child: null,
                    // ... style button kamu
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // CHIPS PECAHAN UANG — 💡 MURNI SEBAGAI EMITTER EVENT
  Widget _buildQuickCashChips(
    KasirController controller,
    ColorScheme colorScheme,
  ) {
    final List<int> pecahanUang = [10000, 20000, 50000, 100000];

    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: pecahanUang.length,
        separatorBuilder: (context, _) => const SizedBox(width: 8),
        itemBuilder: (context, idx) {
          final nilai = pecahanUang[idx];
          return ActionChip(
            elevation: 0,
            backgroundColor: colorScheme.secondaryContainer.withOpacity(0.5),
            side: BorderSide(color: colorScheme.secondary.withOpacity(0.2)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            label: Text(
              "Rp ${nilai == 100000
                  ? '100rb'
                  : nilai == 50000
                  ? '50rb'
                  : nilai == 20000
                  ? '20rb'
                  : '10rb'}",
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSecondaryContainer,
              ),
            ),
            onPressed: () {
              // 💡 SANGAT DUMB UI: Serahkan bulat-bulat angka int pecahan ke controller
              controller.tambahPecahanUang(nilai);
            },
          );
        },
      ),
    );
  }

  // NUMPAD — 💡 MURNI SEBAGAI EMITTER EVENT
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
      "C",
      "0",
      "⌫",
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 2.1,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: tombols.length,
      itemBuilder: (context, index) {
        final label = tombols[index];
        final isDelete = label == "⌫";
        final isClear = label == "C";

        return ElevatedButton(
          onPressed: () {
            // 💡 DUMB SELECTION: Arahkan klik ke fungsi controller masing-masing tujuan
            if (isClear) {
              controller.clearInputUang();
            } else {
              controller.updateUangDiterima(label);
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: isDelete || isClear
                ? (isClear
                      ? colorScheme.tertiaryContainer
                      : colorScheme.errorContainer)
                : colorScheme.surfaceContainerHigh,
            foregroundColor: isDelete || isClear
                ? (isClear
                      ? colorScheme.onTertiaryContainer
                      : colorScheme.onErrorContainer)
                : colorScheme.onSurface,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: Text(
            label,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        );
      },
    );
  }
}
