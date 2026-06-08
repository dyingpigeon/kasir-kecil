import 'package:flutter/material.dart';
import '../widgets/bar_chart_widget.dart';
import '../widgets/financial_details_card.dart';
import '../widgets/laporan_action_buttons.dart';
import '../widgets/metric_card.dart';
import '../widgets/top_products_list.dart';
import '../widgets/transaction_card.dart';

class CustomLaporanView extends StatelessWidget {
  final bool isResultView;
  final ColorScheme colorScheme;
  final VoidCallback
  onActionPressed; // Untuk pindah dari Picker ke Result atau sebaliknya

  const CustomLaporanView({
    super.key,
    required this.isResultView,
    required this.colorScheme,
    required this.onActionPressed,
  });

  @override
  Widget build(BuildContext context) {
    // 🔴 CONDITIONAL RENDERING: Tampilkan Hasil atau Tampilkan Picker Kalender
    return isResultView
        ? _buildCustomResultView(context)
        : _buildCustomPickerView(context);
  }

  // ==========================================
  // 1. FASE MEMILIH TANGGAL (PICKER)
  // ==========================================
  Widget _buildCustomPickerView(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Box Rentang Tanggal (Dari & Sampai)
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF2A2A32),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Column(
                  children: [
                    Text(
                      "Dari",
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                    SizedBox(height: 4),
                    Text(
                      "15 Mei 2026",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12.0),
              child: Icon(Icons.arrow_forward, color: Colors.grey, size: 20),
            ),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white10),
                ),
                child: const Column(
                  children: [
                    Text(
                      "Sampai",
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                    SizedBox(height: 4),
                    Text(
                      "Pilih...",
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Kalender Dummy (Highlight Style Sesuai Mockup)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(Icons.arrow_back_ios, size: 14, color: Colors.grey),
                  Text(
                    "Mei 2026",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                ],
              ),
              const SizedBox(height: 16),
              // Header Nama Hari
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: ["Min", "Sen", "Sel", "Rab", "Kam", "Jum", "Sab"].map(
                  (day) {
                    return SizedBox(
                      width: 32,
                      child: Text(
                        day,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    );
                  },
                ).toList(),
              ),
              const SizedBox(height: 12),
              // Grid Tanggal Statis
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 7,
                childAspectRatio: 1.2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 4,
                children: [
                  _buildCalDay("27", isFaded: true),
                  _buildCalDay("28", isFaded: true),
                  _buildCalDay("29", isFaded: true),
                  _buildCalDay("30", isFaded: true),
                  _buildCalDay("1"),
                  _buildCalDay("2"),
                  _buildCalDay("3"),
                  _buildCalDay("4"),
                  _buildCalDay("5"),
                  _buildCalDay("6"),
                  _buildCalDay("7"),
                  _buildCalDay("8"),
                  _buildCalDay("9"),
                  _buildCalDay("10"),
                  _buildCalDay("11"),
                  _buildCalDay("12"),
                  _buildCalDay("13"),
                  _buildCalDay("14"),
                  _buildCalDay("15", isSelectedEdge: true),
                  _buildCalDay("16", isInRange: true),
                  _buildCalDay("17", isInRange: true),
                  _buildCalDay("18", isInRange: true),
                  _buildCalDay("19", isInRange: true),
                  _buildCalDay("20", isInRange: true),
                  _buildCalDay("21", isInRange: true),
                  _buildCalDay("22", isInRange: true),
                  _buildCalDay("23", isInRange: true),
                  _buildCalDay("24", isInRange: true),
                  _buildCalDay("25", isInRange: true),
                  _buildCalDay("26", isInRange: true),
                  _buildCalDay("27", isInRange: true),
                  _buildCalDay("28", isInRange: true),
                  _buildCalDay("29", isSelectedEdge: true),
                  _buildCalDay("30"),
                  _buildCalDay("31"),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Tombol Eksekusi
        ElevatedButton(
          onPressed: onActionPressed, // Memicu callback setState di file utama
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF16181E),
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Colors.white10),
            ),
          ),
          child: const Text(
            "Lihat laporan 15–29 Mei",
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () {},
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Colors.white10),
            ),
          ),
          child: const Text(
            "Reset",
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // 2. FASE MELIHAT HASIL LAPORAN (RESULT)
  // ==========================================
  Widget _buildCustomResultView(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "15 – 29 Mei 2026",
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            GestureDetector(
              onTap:
                  onActionPressed, // Mengetuk "Ubah range" balik ke kalender picker
              child: const Text(
                "Ubah range",
                style: TextStyle(
                  color: Color(0xFF3F51B5),
                  fontSize: 13,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Grid Ringkasan Custom
        const Row(
          children: [
            Expanded(
              child: MetricCard(title: "Omzet", value: "Rp 2,1 jt"),
            ),
            SizedBox(width: 12),
            Expanded(
              child: MetricCard(title: "Laba bersih", value: "Rp 560k"),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Row(
          children: [
            Expanded(
              child: MetricCard(title: "Transaksi", value: "156"),
            ),
            SizedBox(width: 12),
            Expanded(
              child: MetricCard(title: "Item terjual", value: "412"),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Grafik Omzet Kustom Reusable
        BarChartWidget(
          title: "OMZET PER HARI",
          labels: const ["15", "18", "21", "25", "29"],
          heights: const [3, 4, 3, 4, 5],
          showLegend: false,
          barWidth: 50,
        ),
        const SizedBox(height: 16),
        // Tombol Aksi WhatsApp (Full Green) & CSV
        Row(
          children: [
            Expanded(
              child: ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: colorScheme.primary,
                  foregroundColor: const Color(0xFF121216),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  "WA",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: () {},
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: const BorderSide(color: Colors.white24, width: 1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  backgroundColor: colorScheme.surface,
                ),
                child: const Text(
                  "CSV",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Center(
          child: Text(
            "Hasil laporan custom — range 15–29 Mei",
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ),
      ],
    );
  }

  // Helper Pembuat Sel Kalender Tanggal
  Widget _buildCalDay(
    String text, {
    bool isSelectedEdge = false,
    bool isInRange = false,
    bool isFaded = false,
  }) {
    Color bgColor = Colors.transparent;
    Color textColor = isFaded ? Colors.white30 : Colors.white;

    if (isSelectedEdge) {
      bgColor = const Color(0xFF1A237E);
      textColor = Colors.white;
    } else if (isInRange) {
      bgColor = Colors.white;
      textColor = const Color(0xFF1A237E);
    }

    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: textColor,
          fontWeight: (isSelectedEdge || isInRange)
              ? FontWeight.bold
              : FontWeight.normal,
          fontSize: 14,
        ),
      ),
    );
  }
}
