import 'package:flutter/material.dart';
import 'views/bulanan_laporan_view.dart';
import 'views/tahunan_laporan_view.dart';
import 'views/harian_laporan_view.dart';
import 'package:kasir_kecil/controllers/laporan_controller.dart';
import 'package:kasir_kecil/widgets/header.dart';

class LaporanScreen extends StatefulWidget {
  final bool isActive;
  const LaporanScreen({super.key, required this.isActive});

  @override
  State<LaporanScreen> createState() => _LaporanScreenState();
}

class _LaporanScreenState extends State<LaporanScreen> {
  // 💡 Inisialisasi LaporanController sesungguhnya
  final LaporanController _controller = LaporanController();
  // Timer? _autoRefreshTimer;

  // static const Duration _intervalAktif = Duration(seconds: 10);
  // static const Duration _intervalTidakAktif = Duration(minutes: 5);

  // Mapping filter UI ke Enum Controller
  final List<Map<String, dynamic>> _filterOptions = [
    {"label": "Hari ini", "value": PeriodFilter.hariIni},
    {"label": "Kemarin", "value": PeriodFilter.kemarin},
    {"label": "Bulanan", "value": PeriodFilter.bulanan},
    {"label": "Tahunan", "value": PeriodFilter.tahunan},
    {"label": "Custom", "value": PeriodFilter.custom},
  ];

  @override
  void initState() {
    super.initState();
    // 💡 Muat data pertama kali (default: Hari Ini) saat layar dibuka
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.loadDataInit();
    });
    // _aturAutoRefresh();
  }

  @override
  void didUpdateWidget(LaporanScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _controller
          .refreshDataAktif(); // refresh sekali, persis saat tab BARU jadi aktif
    }
  }

  // void _aturAutoRefresh() {
  //   if (widget.isActive) {
  //     _controller
  //         .refreshDataAktif(); // 🔴 refresh SEKARANG juga, begitu tab jadi aktif
  //   }
  //   _autoRefreshTimer?.cancel();
  //   final interval = widget.isActive ? _intervalAktif : _intervalTidakAktif;
  //   _autoRefreshTimer = Timer.periodic(interval, (_) {
  //     _controller
  //         .refreshDataAktif(); // 🔴 pakai method baru, BUKAN loadDataInit()
  //   });
  // }

  Future<void> _onSwipeRefresh() async {
    await _controller.refreshDataAktif(); // 🔴 sama, untuk swipe-down manual
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Helper sementara untuk memformat angka jadi Rupiah ringkas di UI
  String _formatRupiahLocal(double angka) {
    if (angka >= 1000000) {
      return 'Rp ${(angka / 1000000).toStringAsFixed(1)} jt';
    } else if (angka >= 1000) {
      return 'Rp ${(angka / 1000).toStringAsFixed(0)} rb';
    }
    return 'Rp ${angka.toStringAsFixed(0)}';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final backgroundColor = colorScheme.surface;

    return Scaffold(
      // backgroundColor: backgroundColor,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, child) {
            // 💡 Memetakan transaksi riil ke format yang dimengerti DailyLaporanView
            final mappedTransactions = _controller.transaksiList.map((tx) {
              final dt =
                  DateTime.tryParse(tx['created_at'].toString()) ??
                  DateTime.now();
              final timeStr =
                  "${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";
              final amount = (tx['total_amount'] as num?)?.toDouble() ?? 0.0;
              final rawStatus = tx['status'].toString();

              return {
                "id": tx['invoice_number'] ?? "TRX-${tx['id']}",
                "time": timeStr,
                "desc":
                    "Transaksi", // Info jumlah item bisa ditambahkan jika query DB diupdate
                "total": _formatRupiahLocal(amount),
                "status": rawStatus == 'completed'
                    ? 'lunas'
                    : (rawStatus == 'voided' ? 'void' : rawStatus),
              };
            }).toList();

            // 💡 Memetakan top produk riil ke format UI
            final mappedTopProducts = _controller.topProdukList.map((p) {
              final omzet = (p['total_omzet'] as num?)?.toDouble() ?? 0.0;
              return {
                "name": p['product_name'].toString(),
                "qty":
                    "${p['total_qty']} ${p['product_type'] == 'physical' ? 'pcs' : 'x'}",
                "total": _formatRupiahLocal(omzet),
              };
            }).toList();

            // 💡 Memetakan ringkasan harian (untuk chart/tabel bulanan)
            final mappedSummaries = _controller.chartData.map((c) {
              final omzet = (c['omzet'] as num?)?.toDouble() ?? 0.0;
              return {
                "date": c['label'].toString(),
                "tx":
                    "-", // Placeholder jika jumlah trx tidak ada di query chartData
                "total": _formatRupiahLocal(omzet),
              };
            }).toList();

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
                    title: "Laporan",
                    // 💡 Subtitle sekarang dinamis mengikuti nama periode aktif di controller
                    subtitle: _controller.activePeriod.labelDisplay,
                  ),
                ),

                // ==========================================
                // ZONA 2: KONTEN YANG BISA DI-SCROLL
                // ==========================================
                Expanded(
                  child: _controller.isLoading
                      // 💡 Tampilkan indikator loading saat mengambil data dari DB
                      ? const Center(child: CircularProgressIndicator())
                      : RefreshIndicator(
                          // 🔴 tambahkan ini
                          onRefresh: () =>
                              _controller.refreshDataAktif(), // 🔴 dan ini
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16.0,
                              vertical: 8.0,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildFilterRow(colorScheme),
                                const SizedBox(height: 16),

                                // Routing View Berdasarkan Tipe Filter Aktif
                                // Routing View
                                // ==========================================
                                // ROUTING VIEW LAPORAN YANG BENAR & SINKRON
                                // ==========================================
                                if (_controller.activePeriod.tipe ==
                                        PeriodFilter.hariIni ||
                                    _controller.activePeriod.tipe ==
                                        PeriodFilter.kemarin)
                                  DailyLaporanView(
                                    dateLabel:
                                        _controller.activePeriod.labelDisplay,
                                    ringkasan: _controller.ringkasan,
                                    transactions: mappedTransactions,
                                  )
                                else if (_controller.activePeriod.tipe ==
                                    PeriodFilter.bulanan)
                                  MonthlyLaporanView(
                                    dateLabel:
                                        _controller.activePeriod.labelDisplay,
                                    ringkasan: _controller.ringkasan,
                                    topProducts: mappedTopProducts,
                                    dailySummaries: mappedSummaries,
                                    onPrevMonth: () =>
                                        _controller.navigasiBulan(
                                          -1,
                                        ), // 💡 Fungsi panah mundur bulan
                                    onNextMonth: () =>
                                        _controller.navigasiBulan(
                                          1,
                                        ), // 💡 Fungsi panah maju bulan
                                    canTutupBuku: _controller
                                        .canTutupBuku, // 💡 Cek syarat tombol tutup buku muncul
                                    onTutupBuku: () async {
                                      final sukses = await _controller
                                          .eksekusiTutupBuku();
                                      if (sukses && context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              "Berhasil melakukan tutup buku untuk periode ini.",
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                  )
                                else if (_controller.activePeriod.tipe ==
                                    PeriodFilter.tahunan)
                                  YearlyLaporanView(
                                    dateLabel:
                                        _controller.activePeriod.labelDisplay,
                                    ringkasan: _controller.ringkasan,
                                    topProducts: mappedTopProducts,
                                    monthlySummaries:
                                        mappedSummaries, // Tren omzet bulanan dari chartData
                                    onPrevYear: () => _controller.navigasiTahun(
                                      -1,
                                    ), // 💡 Fungsi panah mundur tahun
                                    onNextYear: () => _controller.navigasiTahun(
                                      1,
                                    ), // 💡 Fungsi panah maju tahun
                                  )
                                else
                                  // CustomLaporanView(
                                  //   isResultView: _controller.isCustomRangeReady,
                                  //   ringkasan: _controller.ringkasan,
                                  //   dari: _controller.customDari,
                                  //   sampai: _controller.customSampai,
                                  //   onSelectDari: (tgl) => _controller.setCustomDari(tgl),
                                  //   onSelectSampai: (tgl) => _controller.setCustomSampai(tgl),
                                  //   onReset: () {
                                  //     // Mengembalikan ke pilihan picker awal
                                  //     _controller.setPeriod(PeriodFilter.custom);
                                  //   },
                                  // )
                                  // else
                                  Center(
                                    child: Text(
                                      "Custom View: ${_controller.activePeriod.labelDisplay}",
                                      style: TextStyle(
                                        color: colorScheme.onSurface,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),

                                const SizedBox(height: 24),
                              ],
                            ),
                          ),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildFilterRow(ColorScheme colorScheme) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _filterOptions.map((option) {
          final label = option["label"] as String;
          final filterValue = option["value"] as PeriodFilter;
          final isSelected = _controller.activePeriod.tipe == filterValue;

          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: InkWell(
              onTap: () {
                // 💡 Ganti periode melalui controller
                if (!isSelected) {
                  _controller.setPeriod(filterValue);
                }
              },
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? colorScheme.primaryContainer
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSelected
                        ? Colors.transparent
                        : colorScheme.outlineVariant,
                  ),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    color: isSelected
                        ? colorScheme.onPrimaryContainer
                        : colorScheme.onSurfaceVariant,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                    fontSize: 13,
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
