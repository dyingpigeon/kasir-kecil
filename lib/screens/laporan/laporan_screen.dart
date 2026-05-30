import 'package:flutter/material.dart';

class LaporanScreen extends StatelessWidget {
  const LaporanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Sinkronisasi warna dark premium Padeharang
    final backgroundColor = const Color(0xFF121216);
    final cardColor = const Color(0xFF1E1E24);
    final theme = ThemeData.dark();

    // Data Dummy untuk Produk Terlaris
    final List<Map<String, dynamic>> produkTerlaris = [
      {
        "nama": "Indomie",
        "jumlah": 18,
        "ratio": 18 / 18,
      }, // 18 pcs sebagai acuan bar penuh
      {"nama": "Aqua", "jumlah": 13, "ratio": 13 / 18},
      {"nama": "Buku Tulis", "jumlah": 9, "ratio": 9 / 18},
      {"nama": "Sabun", "jumlah": 6, "ratio": 6 / 18},
    ];

    // Data Dummy untuk Riwayat Transaksi
    final List<Map<String, dynamic>> riwayatTransaksi = [
      {"id": "TRX-001", "waktu": "09:10", "item": 3, "total": "Rp 16.500"},
      {"id": "TRX-002", "waktu": "09:34", "item": 2, "total": "Rp 37.000"},
      {"id": "TRX-003", "waktu": "10:01", "item": 1, "total": "Rp 8.500"},
    ];

    return Theme(
      data: theme,
      child: Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          backgroundColor: backgroundColor,
          elevation: 0,
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Laporan",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 2),
              Text(
                "Minggu, 10 Mei 2026",
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                // TODO: Logika konfirmasi Tutup Buku harian
              },
              child: const Text(
                "Tutup Buku",
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ==========================================
              // GRID 2x2: METRIK RINGKASAN UTAMA
              // ==========================================
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                childAspectRatio: 1.5,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                children: [
                  _buildMetrikCard(
                    cardColor,
                    "Omzet hari ini",
                    "Rp 287.500",
                    subtitle: "+12% dari kemarin",
                    subtitleColor: Colors.green,
                  ),
                  _buildMetrikCard(
                    cardColor,
                    "Transaksi",
                    "24",
                    subtitle: "avg Rp 11.979",
                  ),
                  _buildMetrikCard(
                    cardColor,
                    "Item terjual",
                    "61",
                    subtitle: "dari 18 produk",
                  ),
                  _buildMetrikCard(
                    cardColor,
                    "Stok habis",
                    "2",
                    subtitle: "produk perlu restock",
                    valueColor: Colors.redAccent,
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ==========================================
              // SEKSI: PRODUK TERLARIS HARI INI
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
                      "Produk terlaris hari ini",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ...produkTerlaris.map((item) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 80,
                              child: Text(
                                item['nama'],
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.white70,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Container(
                                height: 8,
                                decoration: BoxDecoration(
                                  color: Colors.white10,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: item['ratio'] as double,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: const Color(
                                        0xFF223344,
                                      ), // Warna bar biru gelap tipis sesuai gambar
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              "${item['jumlah']} pcs",
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ==========================================
              // SEKSI: RIWAYAT TRANSAKSI
              // ==========================================
              const Text(
                "Riwayat transaksi",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 10),
              ...riwayatTransaksi.map((trx) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            trx['id'],
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "${trx['waktu']} · ${trx['item']} item",
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            trx['total'],
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFF1E3A1E,
                              ), // Hijau lunas transparan
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              "lunas",
                              style: TextStyle(
                                color: Color(0xFF81C784),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 16),

              // ==========================================
              // TOMBOL UTAMA: KIRIM LAPORAN KE WHATSAPP
              // ==========================================
              OutlinedButton.icon(
                onPressed: () {
                  // TODO: Integrasi kirim teks format laporan ke API WhatsApp share
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: const BorderSide(color: Colors.white24, width: 1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  backgroundColor: cardColor,
                ),
                icon: const Icon(Icons.share, size: 18, color: Colors.white),
                label: const Text(
                  "Kirim Laporan ke WhatsApp",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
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

  // WIDGET KUSTOM: KARTU GRID METRIK
  Widget _buildMetrikCard(
    Color cardColor,
    String title,
    String value, {
    required String subtitle,
    Color? subtitleColor,
    Color? valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: valueColor ?? Colors.white,
            ),
          ),
          Text(
            subtitle,
            style: TextStyle(color: subtitleColor ?? Colors.grey, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
