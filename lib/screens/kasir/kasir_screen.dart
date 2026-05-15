import 'package:flutter/material.dart';
import 'package:kasir_kecil/widgets/header.dart';
import 'package:kasir_kecil/controllers/kasir_controller.dart';
import 'package:kasir_kecil/database/database_helper.dart';

import 'widgets/display_nominal.dart';
import 'widgets/numpad_section.dart';
import 'widgets/keranjang_section.dart';

class KasirScreen extends StatefulWidget {
  const KasirScreen({super.key});

  @override
  State<KasirScreen> createState() => _KasirScreenState();
}

class _KasirScreenState extends State<KasirScreen> {
  final KasirController _controller = KasirController();
  String _activeView = "numpad";

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 🔴 1. Ambil warna skema dari tema yang sedang aktif
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      // Hapus hardcoded background color, otomatis pakai scaffoldBackgroundColor dari tema Anda
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, child) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 8.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CustomHeader(
                    title: "Kasir",
                    subtitle: "Minggu, 10 Mei 2026",
                    actionButton: ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _activeView = (_activeView == "numpad")
                              ? "testing"
                              : "numpad";
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        // 🔴 2. Tombol header pakai warna primary dinamis (Teal/Turquoise)
                        backgroundColor: colorScheme.primary,
                        foregroundColor: colorScheme.onPrimary,
                      ),
                      child: Text(
                        _activeView == "numpad"
                            ? "Lihat Testing"
                            : "Lihat Numpad",
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  DisplayNominal(nominal: _controller.nominal),

                  const SizedBox(height: 16),

                  Container(
                    constraints: const BoxConstraints(minHeight: 200),
                    child: _activeView == "numpad"
                        ? NumpadSection(
                            onKeyTap: (key) => _controller.updateNominal(key),
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                "Mode Testing Database",
                                style: TextStyle(
                                  // 🔴 3. Warna teks testing dinamis (onSurface)
                                  color: colorScheme.onSurface,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 20),
                              ElevatedButton(
                                onPressed: () async {
                                  await DatabaseHelper.instance
                                      .cekIsiTabelTransaksi();
                                },
                                style: ElevatedButton.styleFrom(
                                  // 🔴 4. Tombol testing pakai warna secondary dinamis
                                  backgroundColor: colorScheme.secondary,
                                  foregroundColor: colorScheme.onSecondary,
                                ),
                                child: const Text(
                                  "Cek Isi Transaksi di Console",
                                ),
                              ),
                            ],
                          ),
                  ),

                  const SizedBox(height: 16),
                  KeranjangSection(
                    keranjang: _controller.keranjang,
                    onHapusItem: (index) =>
                        _controller.hapusItemKeranjang(index),
                  ),
                  const SizedBox(height: 20),

                  ElevatedButton(
                    onPressed: () => _controller.prosesPembayaran(context),
                    style: ElevatedButton.styleFrom(
                      // 🔴 5. Tombol utama pakai warna primary terisi penuh (Solid Teal/Turquoise)
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      // Opsional: Tambahkan sedikit bayangan elevasi agar terlihat modern
                      elevation: 2,
                    ),
                    child: const Text(
                      "Bayar & Simpan",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
