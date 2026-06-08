import 'package:flutter/material.dart';
import 'views/bulanan_laporan_view.dart';
import 'views/tahunan_laporan_view.dart';
import 'views/harian_laporan_view.dart';
import 'package:kasir_kecil/controllers/kasir_controller.dart';
import 'package:kasir_kecil/widgets/header.dart';


class LaporanScreen extends StatefulWidget {
  const LaporanScreen({super.key});

  @override
  State<LaporanScreen> createState() => _LaporanScreenState();
}

class _LaporanScreenState extends State<LaporanScreen> {
  final KasirController _controller = KasirController();

  String _selectedFilter = "Hari ini";
  final List<String> _filters = [
    "Hari ini",
    "Kemarin",
    "Bulanan",
    "Tahunan",
    "Custom",
  ];

  // DATA DUMMY
  final List<Map<String, dynamic>> _dailyTransactions = [
    {
      "id": "TRX-001",
      "time": "09:10",
      "desc": "3 item",
      "total": "Rp 16.500",
      "status": "lunas",
    },
    {
      "id": "TRX-002",
      "time": "09:34",
      "desc": "2 item",
      "total": "Rp 37.000",
      "status": "lunas",
    },
  ];
  final List<Map<String, dynamic>> _topProductsMonth = [
    {"name": "Indomie Goreng", "qty": "312 pcs", "total": "Rp 1,1 jt"},
  ];
  final List<Map<String, dynamic>> _dailySummaries = [
    {"date": "29 Mei", "tx": "24 transaksi", "total": "Rp 287.500"},
  ];
  final List<Map<String, dynamic>> _topProductsYear = [
    {"name": "Indomie Goreng", "qty": "1.842 pcs", "total": "Rp 6,4 jt"},
  ];

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, child) {
            return Column(
              children: [
                // ==========================================
                // ZONA 1: HEADER & SWITCHER (STIKY/DIAM)
                // ==========================================
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  child: CustomHeader(
                    title: "Laporan", // Atau judul halamanmu
                    subtitle: "Minggu, 29 Mei 2026",
                    // ... action button kamu ...
                  ),
                ),

                // ==========================================
                // ZONA 2: KONTEN YANG BISA DI-SCROLL
                // ==========================================
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 8.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildFilterRow(),
                        const SizedBox(height: 20),

                        // Routing View kamu di sini
                        if (_selectedFilter == "Hari ini" ||
                            _selectedFilter == "Kemarin")
                          DailyLaporanView(transactions: _dailyTransactions)
                        else if (_selectedFilter == "Bulanan")
                          MonthlyLaporanView(
                            topProducts: _topProductsMonth,
                            dailySummaries: _dailySummaries,
                          )
                        else if (_selectedFilter == "Tahunan")
                          YearlyLaporanView(topProducts: _topProductsYear)
                        else
                          const Center(child: Text("Custom View")),

                        const SizedBox(height: 30),
                      ],
                    ),
                  ),
                ),

                // ==========================================
                // ZONA 3: FOOTER (STIKY/DIAM)
                // ==========================================
                // Jika ada sticky bar di bawah, pasang di sini
                // StickyCheckoutBar(...),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildFilterRow() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _filters.map((filter) {
          final isSelected = filter == _selectedFilter;
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: InkWell(
              onTap: () => setState(() => _selectedFilter = filter),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF1E2036)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSelected ? Colors.transparent : Colors.white10,
                  ),
                ),
                child: Text(
                  filter,
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.white60,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
