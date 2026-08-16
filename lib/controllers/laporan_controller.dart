// import 'package:flutter/material.dart';
// import 'package:intl/intl.dart';
// import 'dart:convert';

// import 'package:kasir_kecil/database/database_helper.dart';

// // =======================================================================
// // ENUM & MODEL HELPER
// // =======================================================================

// enum PeriodFilter { hariIni, kemarin, bulanan, tahunan, custom }

// enum LaporanTab { ringkasan, transaksi, topProduk, trenMargin }

// class PeriodRange {
//   final DateTime dari;
//   final DateTime sampai;
//   final PeriodFilter tipe;

//   PeriodRange({required this.dari, required this.sampai, required this.tipe});

//   // String get labelDisplay {
//   //   switch (tipe) {
//   //     case PeriodFilter.hariIni:
//   //       return 'Hari ini';
//   //     case PeriodFilter.kemarin:
//   //       return 'Kemarin';
//   //     case PeriodFilter.bulanan:
//   //       return '${_bulanStr(dari.month)} ${dari.year}';
//   //     case PeriodFilter.tahunan:
//   //       return '${dari.year}';
//   //     case PeriodFilter.custom:
//   //       return '${_fmt(dari)} – ${_fmt(sampai)}';
//   //   }
//   // }

//   String get labelDisplay {
//     switch (tipe) {
//       case PeriodFilter.hariIni:
//         return 'Hari ini';
//       case PeriodFilter.kemarin:
//         return 'Kemarin';
//       case PeriodFilter.bulanan:
//         return '${_bulanStr(dari.month)} ${dari.year}';
//       case PeriodFilter.tahunan:
//         return '${dari.year}';
//       case PeriodFilter.custom:
//         // 🟢 PERUBAHAN: Jika tanggal awal & akhir sama, tampilkan satu tanggal saja
//         if (dari.year == sampai.year &&
//             dari.month == sampai.month &&
//             dari.day == sampai.day) {
//           return _fmt(dari);
//         }
//         return '${_fmt(dari)} – ${_fmt(sampai)}';
//     }
//   }

//   bool get isBulanan => tipe == PeriodFilter.bulanan;
//   bool get isTahunan => tipe == PeriodFilter.tahunan;
//   bool get isHarian =>
//       tipe == PeriodFilter.hariIni || tipe == PeriodFilter.kemarin;

//   bool get isTutupBukuEligible {
//     final now = DateTime.now();
//     if (tipe != PeriodFilter.bulanan) return false;
//     return dari.year < now.year ||
//         (dari.year == now.year && dari.month < now.month);
//   }

//   String _fmt(DateTime d) =>
//       '${d.day.toString().padLeft(2, '0')} ${_bulanStr(d.month)} ${d.year}';

//   String _bulanStr(int bulan) {
//     const nama = [
//       '',
//       'Jan',
//       'Feb',
//       'Mar',
//       'Apr',
//       'Mei',
//       'Jun',
//       'Jul',
//       'Ags',
//       'Sep',
//       'Okt',
//       'Nov',
//       'Des',
//     ];
//     return nama[bulan];
//   }
// }

// // =======================================================================
// // LAPORAN CONTROLLER
// // =======================================================================

// class LaporanController with ChangeNotifier {
//   // =======================================================================
//   // 1. STATE VARIABLES (PRIVATE)
//   // =======================================================================

//   bool _isLoading = false;
//   bool _isTxLoading = false;
//   bool _isPeriodClosed = false;
//   bool _hasMoreTransaksi = false;

//   int _txOffset = 0;
//   static const int _txPageSize = 20;
//   int? _activeAuditId;

//   String _transaksiFilter = 'Semua';
//   String _transaksiSearch = '';

//   DateTime? _customDari;
//   DateTime? _customSampai;

//   PeriodRange _activePeriod = _buildPeriod(PeriodFilter.hariIni);
//   Map<String, dynamic> _ringkasan = {};
//   Map<String, dynamic>? _closingData;
//   Map<String, dynamic>? _activeAuditSession;

//   List<Map<String, dynamic>> _chartData = [];
//   List<Map<String, dynamic>> _trendMarginData = [];
//   List<Map<String, dynamic>> _transaksiList = [];
//   List<Map<String, dynamic>> _topProdukList = [];
//   List<Map<String, dynamic>> _auditItems = [];
//   List<Map<String, dynamic>> _riwayatAudit = [];

//   List<Map<String, dynamic>> _peakHoursData = [];
//   List<Map<String, dynamic>> _lowStockProducts = [];

//   List<Map<String, dynamic>> _dailySummaries = [];

//   List<Map<String, dynamic>> _monthlySummaries = [];

//   // =======================================================================
//   // 2. PUBLIC GETTERS (READ-ONLY)
//   // =======================================================================

//   bool get isLoading => _isLoading;
//   bool get isTxLoading => _isTxLoading;
//   bool get isPeriodClosed => _isPeriodClosed;
//   bool get hasMoreTransaksi => _hasMoreTransaksi;

//   String get transaksiFilter => _transaksiFilter;
//   String get transaksiSearch => _transaksiSearch;

//   DateTime? get customDari => _customDari;
//   DateTime? get customSampai => _customSampai;

//   PeriodRange get activePeriod => _activePeriod;
//   Map<String, dynamic>? get closingData => _closingData;
//   Map<String, dynamic>? get activeAuditSession => _activeAuditSession;
//   int? get activeAuditId => _activeAuditId;

//   Map<String, dynamic> get ringkasan => Map.unmodifiable(_ringkasan);
//   List<Map<String, dynamic>> get chartData => List.unmodifiable(_chartData);
//   List<Map<String, dynamic>> get trendMarginData =>
//       List.unmodifiable(_trendMarginData);
//   List<Map<String, dynamic>> get transaksiList =>
//       List.unmodifiable(_transaksiList);
//   List<Map<String, dynamic>> get topProdukList =>
//       List.unmodifiable(_topProdukList);
//   List<Map<String, dynamic>> get auditItems => List.unmodifiable(_auditItems);
//   List<Map<String, dynamic>> get riwayatAudit =>
//       List.unmodifiable(_riwayatAudit);

//   List<Map<String, dynamic>> get peakHoursData =>
//       List.unmodifiable(_peakHoursData);
//   List<Map<String, dynamic>> get lowStockProducts =>
//       List.unmodifiable(_lowStockProducts);

//   List<Map<String, dynamic>> get dailySummaries =>
//       List.unmodifiable(_dailySummaries);

//   List<Map<String, dynamic>> get monthlySummaries =>
//       List.unmodifiable(_monthlySummaries);

//   // =======================================================================
//   // 3. COMPUTED STATE (LOGICAL GETTERS)
//   // =======================================================================

//   bool get canTutupBuku =>
//       _activePeriod.isTutupBukuEligible && !_isPeriodClosed;
//   bool get hasData => _ringkasan.isNotEmpty;
//   bool get isCustomRangeReady => _customDari != null && _customSampai != null;

//   double get totalOmzet =>
//       (_ringkasan['total_revenue'] as num?)?.toDouble() ?? 0.0;
//   double get labaBersih =>
//       (_ringkasan['net_profit'] as num?)?.toDouble() ?? 0.0;
//   double get labaKotor =>
//       (_ringkasan['gross_profit'] as num?)?.toDouble() ?? 0.0;
//   double get totalHpp => (_ringkasan['total_hpp'] as num?)?.toDouble() ?? 0.0;
//   double get totalBebanKerugian =>
//       (_ringkasan['total_loss'] as num?)?.toDouble() ?? 0.0;
//   int get jumlahTransaksi =>
//       (_ringkasan['total_transactions'] as num?)?.toInt() ?? 0;

//   double get rataRataTransaksi =>
//       jumlahTransaksi > 0 ? totalOmzet / jumlahTransaksi : 0.0;
//   double get marginPersen =>
//       totalOmzet > 0 ? (labaBersih / totalOmzet) * 100 : 0.0;

//   int get auditItemsPending =>
//       _auditItems.where((i) => i['status'] == 'pending').length;

//   int get auditSelisihBelumTertangani {
//     return _auditItems
//         .where(
//           (i) =>
//               i['status'] == 'checked' &&
//               (i['qty_diff'] as num? ?? 0) != 0 &&
//               i['resolved'] == 0,
//         )
//         .length;
//   }

//   // =======================================================================
//   // 4. PERIOD NAVIGATION & INITIALIZATION
//   // =======================================================================

//   Future<void> loadDataInit() async {
//     await setPeriod(PeriodFilter.hariIni);
//     await loadRiwayatAudit();
//   }

//   /// Muat ulang data untuk periode/filter yang SEDANG AKTIF saat ini.
//   /// Beda dari loadDataInit() — method ini TIDAK mengubah _activePeriod,
//   /// cocok dipakai untuk refresh manual (swipe) maupun auto-refresh berkala.
//   Future<void> refreshDataAktif() async {
//     await _loadSemuaData();
//   }

//   // Future<void> setPeriod(PeriodFilter filter, {int? bulan, int? tahun}) async {
//   //   _activePeriod = _buildPeriod(filter, bulan: bulan, tahun: tahun);
//   //   await _loadSemuaData();
//   // }

//   Future<void> navigasiBulan(int delta) async {
//     if (!_activePeriod.isBulanan) return;
//     final current = _activePeriod.dari;
//     int bulanBaru = current.month + delta;
//     int tahunBaru = current.year;

//     if (bulanBaru > 12) {
//       bulanBaru = 1;
//       tahunBaru++;
//     } else if (bulanBaru < 1) {
//       bulanBaru = 12;
//       tahunBaru--;
//     }

//     await setPeriod(PeriodFilter.bulanan, bulan: bulanBaru, tahun: tahunBaru);
//   }

//   Future<void> navigasiTahun(int delta) async {
//     if (!_activePeriod.isTahunan) return;
//     final tahunBaru = _activePeriod.dari.year + delta;
//     await setPeriod(PeriodFilter.tahunan, tahun: tahunBaru);
//   }

//   // =======================================================================
//   // 🟢 FUNGSI BARU UNTUK NAVIGASI VIA PICKER (UX UPDATE)
//   // =======================================================================

//   /// Mengatur laporan untuk satu hari spesifik dari DatePicker
//   Future<void> setHarianSpesifik(DateTime tanggal) async {
//     _activePeriod = PeriodRange(
//       dari: DateTime(tanggal.year, tanggal.month, tanggal.day, 0, 0, 0),
//       sampai: DateTime(tanggal.year, tanggal.month, tanggal.day, 23, 59, 59),
//       // Kita set tipenya custom agar labelDisplay merender tanggalnya, bukan teks "Hari Ini"
//       tipe: PeriodFilter.custom,
//     );
//     await _loadSemuaData();
//   }

//   /// Mengatur laporan bulanan langsung ke bulan & tahun pilihan pengguna
//   Future<void> setBulananSpesifik(int tahun, int bulan) async {
//     await setPeriod(PeriodFilter.bulanan, tahun: tahun, bulan: bulan);
//   }

//   /// Mengatur laporan tahunan langsung ke tahun pilihan pengguna
//   Future<void> setTahunanSpesifik(int tahun) async {
//     await setPeriod(PeriodFilter.tahunan, tahun: tahun);
//   }

//   void setCustomDari(DateTime tanggal) {
//     _customDari = tanggal;
//     _customSampai = null;
//     notifyListeners();
//   }

//   // 1. Ubah setCustomSampai agar tidak langsung memuat data
//   Future<void> setCustomSampai(DateTime tanggal) async {
//     _customSampai = tanggal;
//     notifyListeners();
//     // Hapus panggilan _loadSemuaData() di sini
//   }

//   // 3. Tambahkan method untuk refresh custom laporan
//   Future<void> refreshCustomLaporan() async {
//     if (_customDari == null || _customSampai == null) return;

//     _activePeriod = PeriodRange(
//       dari: _customDari!,
//       sampai: DateTime(
//         _customSampai!.year,
//         _customSampai!.month,
//         _customSampai!.day,
//         23,
//         59,
//         59,
//       ),
//       tipe: PeriodFilter.custom,
//     );
//     await _loadSemuaData();
//   }

//   // 4. (Opsional) Ubah setPeriod untuk custom agar tidak membuat periode default
//   Future<void> setPeriod(PeriodFilter filter, {int? bulan, int? tahun}) async {
//     if (filter == PeriodFilter.custom) {
//       // Jika custom, kita tidak langsung memuat data, biarkan user pilih dulu
//       _activePeriod = _buildPeriod(
//         filter,
//         bulan: bulan,
//         tahun: tahun,
//       ); // tetap default, tapi nanti di-refresh di refreshCustomLaporan
//       notifyListeners();
//       return;
//     }
//     _activePeriod = _buildPeriod(filter, bulan: bulan, tahun: tahun);

//     // Wajib muat ulang semua data database berdasarkan rentang tanggal periode baru
//     await _loadSemuaData();
//     // ... kode yang sudah ada untuk filter lain
//   }

//   // Dan di setPeriod, untuk custom, kita biarkan _activePeriod diatur di refreshCustomLaporan
//   // atau kita ubah _buildPeriod untuk custom agar tidak menggunakan now.

//   // =======================================================================
//   // 5. INTERNAL DATA LOADERS
//   // =======================================================================

//   // Future<void> _loadSemuaData() async {
//   //   _isLoading = true;
//   //   _ringkasan = {};
//   //   _chartData = [];
//   //   _trendMarginData = [];
//   //   _transaksiList = [];
//   //   _topProdukList = [];
//   //   _peakHoursData = [];
//   //   _lowStockProducts = [];
//   //   _dailySummaries = [];
//   //   _txOffset = 0;
//   //   notifyListeners();

//   //   try {
//   //     // KUNCI: Cek status tutup buku HARUS dilakukan pertama kali
//   //     await _cekStatusTutupBuku();

//   //     // Setelah tahu apakah bulan ini arsip atau bukan, baru load datanya
//   //     await Future.wait([
//   //       _loadRingkasan(),
//   //       _loadChartData(),
//   //       _loadTrendMargin(),
//   //       _loadTopProduk(),
//   //       _loadPeakHours(),
//   //       _loadLowStock(),
//   //       _loadDailySummaries(),
//   //       _loadTransaksi(reset: true),
//   //     ]);
//   //   } catch (e, stacktrace) {
//   //     // 🟢 Jika ada error SQL, akan muncul di log dan tidak bikin infinite loading
//   //     debugPrint("❌ ERROR LOAD LAPORAN: $e");
//   //     debugPrint(stacktrace.toString());
//   //   } finally {
//   //     // 🟢 Pastikan loading berhenti apa pun yang terjadi
//   //     _isLoading = false;
//   //     notifyListeners();
//   //   }
//   // }
//   Future<void> _loadSemuaData() async {
//     _isLoading = true;
//     _ringkasan = {};
//     _chartData = [];
//     _trendMarginData = [];
//     _transaksiList = [];
//     _topProdukList = [];
//     _peakHoursData = [];
//     _lowStockProducts = [];
//     _dailySummaries = [];
//     _monthlySummaries = []; // 🟢 Reset state bulanan
//     _txOffset = 0;
//     notifyListeners();

//     try {
//       // KUNCI: Cek status tutup buku HARUS dilakukan pertama kali
//       await _cekStatusTutupBuku();

//       // Setelah tahu apakah bulan ini arsip atau bukan, baru load datanya
//       await Future.wait([
//         _loadRingkasan(),
//         _loadChartData(),
//         _loadTrendMargin(),
//         _loadTopProduk(),
//         _loadPeakHours(),
//         _loadLowStock(),
//         // 🟢 Panggil kueri sesuai dengan tipe periode aktif
//         _activePeriod.isTahunan
//             ? _loadYearlySummaries()
//             : _loadDailySummaries(),
//         _loadTransaksi(reset: true),
//       ]);
//     } catch (e, stacktrace) {
//       debugPrint("❌ ERROR LOAD LAPORAN: $e");
//       debugPrint(stacktrace.toString());
//     } finally {
//       _isLoading = false;
//       notifyListeners();
//     }
//   }

//   // Future<void> _loadRingkasan() async {
//   //   final laporan = DatabaseHelperNew.instance.laporan;

//   //   _ringkasan = await laporan.getRingkasan(
//   //     dari: _activePeriod.dari,
//   //     sampai: _activePeriod.sampai,
//   //     isPeriodClosed: _isPeriodClosed,
//   //     closingData: _closingData,
//   //   );

//   //   // Ambil perbandingan omzet periode sebelumnya jika diaktifkan
//   //   final settingValue = await DatabaseHelperNew.instance.setting.get(
//   //     'show_period_comparison',
//   //   );
//   //   if (settingValue == '1') {
//   //     final prevOmzet = await laporan.getOmzetPeriodeSebelumnya(
//   //       isBulanan: _activePeriod.isBulanan,
//   //       isHarian: _activePeriod.isHarian,
//   //       dari: _activePeriod.dari,
//   //     );
//   //     _ringkasan['prev_omzet'] = prevOmzet;
//   //     _ringkasan['show_comparison'] = true;
//   //   } else {
//   //     _ringkasan['prev_omzet'] = 0;
//   //     _ringkasan['show_comparison'] = false;
//   //   }
//   // }

//   Future<void> _loadRingkasan() async {
//     final laporan = DatabaseHelperNew.instance.laporan;

//     // 🟢 Cabang Khusus Tahunan
//     if (_activePeriod.isTahunan) {
//       _ringkasan = await laporan.getYearlyRingkasan(_activePeriod.dari.year);
//       _ringkasan['prev_omzet'] =
//           0; // Matikan perbandingan untuk tahunan sementara
//       _ringkasan['show_comparison'] = false;
//       return; // Berhenti di sini
//     }

//     // --- Kueri Harian / Bulanan Asli ---
//     _ringkasan = await laporan.getRingkasan(
//       dari: _activePeriod.dari,
//       sampai: _activePeriod.sampai,
//       isPeriodClosed: _isPeriodClosed,
//       closingData: _closingData,
//     );

//     final settingValue = await DatabaseHelperNew.instance.setting.get(
//       'show_period_comparison',
//     );
//     if (settingValue == '1') {
//       final prevOmzet = await laporan.getOmzetPeriodeSebelumnya(
//         isBulanan: _activePeriod.isBulanan,
//         isHarian: _activePeriod.isHarian,
//         dari: _activePeriod.dari,
//       );
//       _ringkasan['prev_omzet'] = prevOmzet;
//       _ringkasan['show_comparison'] = true;
//     } else {
//       _ringkasan['prev_omzet'] = 0;
//       _ringkasan['show_comparison'] = false;
//     }
//   }

//   Future<void> _loadChartData() async {
//     _chartData = await DatabaseHelperNew.instance.laporan.getChartData(
//       dari: _activePeriod.dari,
//       sampai: _activePeriod.sampai,
//       isHarian: _activePeriod.isHarian,
//       isBulananOrCustom:
//           _activePeriod.isBulanan || _activePeriod.tipe == PeriodFilter.custom,
//     );
//   }

//   Future<void> _loadTrendMargin() async {
//     final raw = await DatabaseHelperNew.instance.laporan.getTrendMargin(
//       dari: _activePeriod.dari,
//       sampai: _activePeriod.sampai,
//       isHarian: _activePeriod.isHarian,
//     );

//     _trendMarginData = raw.map((row) {
//       double omzet = (row['omzet'] as num?)?.toDouble() ?? 0.0;
//       double labaKotor = (row['laba_kotor'] as num?)?.toDouble() ?? 0.0;
//       double margin = omzet > 0 ? (labaKotor / omzet) * 100 : 0.0;
//       return {...row, 'margin_persen': margin};
//     }).toList();
//   }

//   // Future<void> _loadTopProduk() async {
//   //   _topProdukList = await DatabaseHelperNew.instance.laporan.getTopProduk(
//   //     dari: _activePeriod.dari,
//   //     sampai: _activePeriod.sampai,
//   //   );
//   // }

//   Future<void> _loadTopProduk() async {
//     _topProdukList = await DatabaseHelperNew.instance.laporan.getTopProduk(
//       dari: _activePeriod.dari,
//       sampai: _activePeriod.sampai,
//       isPeriodClosed: _isPeriodClosed, // 🟢 Kirim status
//       closingData: _closingData, // 🟢 Kirim data arsip
//     );
//   }

//   // 🟢 Fungsi baru untuk grafik harian
//   Future<void> _loadDailySummaries() async {
//     _dailySummaries = await DatabaseHelperNew.instance.laporan.getDailySummary(
//       dari: _activePeriod.dari,
//       sampai: _activePeriod.sampai,
//       isPeriodClosed: _isPeriodClosed,
//       closingData: _closingData,
//     );
//   }

//   // 🟢 Fungsi baru untuk memuat grafik 12 bulan
//   Future<void> _loadYearlySummaries() async {
//     _monthlySummaries = await DatabaseHelperNew.instance.laporan
//         .getYearlyMonthlySummaries(_activePeriod.dari.year);
//   }

//   Future<void> _loadPeakHours() async {
//     _peakHoursData = await DatabaseHelperNew.instance.laporan.getPeakHours(
//       dari: _activePeriod.dari,
//       sampai: _activePeriod.sampai,
//     );
//   }

//   Future<void> _loadLowStock() async {
//     _lowStockProducts = await DatabaseHelperNew.instance.laporan
//         .getLowStockProducts();
//   }

//   Future<void> _cekStatusTutupBuku() async {
//     if (!_activePeriod.isBulanan) {
//       _isPeriodClosed = false;
//       _closingData = null;
//       return;
//     }

//     _closingData = await DatabaseHelperNew.instance.laporan.getClosingData(
//       _activePeriod.dari.year,
//       _activePeriod.dari.month,
//     );
//     _isPeriodClosed = _closingData != null;
//   }

//   // =======================================================================
//   // 6. TRANSACTIONS PIPELINE & PAGINATION
//   // =======================================================================

//   // Future<void> _loadTransaksi({bool reset = false}) async {
//   //   if (reset) {
//   //     _txOffset = 0;
//   //     _transaksiList = [];
//   //   }

//   //   _isTxLoading = true;
//   //   notifyListeners();

//   //   final result = await DatabaseHelperNew.instance.laporan.getTransaksiPage(
//   //     dari: _activePeriod.dari,
//   //     sampai: _activePeriod.sampai,
//   //     filter: _transaksiFilter,
//   //     search: _transaksiSearch,
//   //     limit: _txPageSize,
//   //     offset: _txOffset,
//   //   );

//   //   _hasMoreTransaksi = result.length > _txPageSize;
//   //   final data = _hasMoreTransaksi ? result.sublist(0, _txPageSize) : result;

//   //   if (reset) {
//   //     _transaksiList = List.from(data);
//   //   } else {
//   //     _transaksiList = [..._transaksiList, ...data];
//   //   }

//   //   _txOffset += data.length;
//   //   _isTxLoading = false;
//   //   notifyListeners();
//   // }

//   // Future<void> _loadTransaksi({bool reset = false}) async {
//   //   if (reset) {
//   //     _txOffset = 0;
//   //     _transaksiList = [];
//   //   }

//   //   _isTxLoading = true;
//   //   notifyListeners();

//   //   final result = await DatabaseHelperNew.instance.laporan.getTransaksiPage(
//   //     dari: _activePeriod.dari,
//   //     sampai: _activePeriod.sampai,
//   //     filter: _transaksiFilter,
//   //     search: _transaksiSearch,
//   //     limit: _txPageSize,
//   //     offset: _txOffset,
//   //   );

//   //   // 🛡️ Guard Clause: Jika widget/layar sudah ditutup saat DB selesai query
//   //   if (!hasListeners) return;

//   //   _hasMoreTransaksi = result.length > _txPageSize;
//   //   final data = _hasMoreTransaksi ? result.sublist(0, _txPageSize) : result;

//   //   if (reset) {
//   //     _transaksiList = List.from(data);
//   //   } else {
//   //     _transaksiList = [..._transaksiList, ...data];
//   //   }

//   //   _txOffset += data.length;
//   //   _isTxLoading = false;
//   //   notifyListeners();
//   // }

//   Future<void> _loadTransaksi({bool reset = false}) async {
//     if (reset) {
//       _txOffset = 0;
//       _transaksiList = [];
//     }

//     _isTxLoading = true;
//     notifyListeners();

//     // 💡 Tentukan rentang tanggal
//     DateTime? dariDate;
//     DateTime? sampaiDate;

//     if (_transaksiFilter == 'Hari Ini') {
//       final now = DateTime.now();
//       dariDate = DateTime(now.year, now.month, now.day, 0, 0, 0);
//       sampaiDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
//     }
//     // Jika 'Semua', 'Lunas', 'Void' -> dariDate & sampaiDate tetap null (tampilkan sepanjang masa)

//     final result = await DatabaseHelperNew.instance.laporan.getTransaksiPage(
//       dari: dariDate,
//       sampai: sampaiDate,
//       filter: _transaksiFilter,
//       search: _transaksiSearch,
//       limit: _txPageSize,
//       offset: _txOffset,
//     );

//     if (!hasListeners) return;

//     _hasMoreTransaksi = result.length > _txPageSize;
//     final data = _hasMoreTransaksi ? result.sublist(0, _txPageSize) : result;

//     if (reset) {
//       _transaksiList = List.from(data);
//     } else {
//       _transaksiList = [..._transaksiList, ...data];
//     }

//     _txOffset += data.length;
//     _isTxLoading = false;
//     notifyListeners();
//   }

//   Future<void> loadMoreTransaksi() async {
//     if (!_hasMoreTransaksi || _isTxLoading) return;
//     await _loadTransaksi();
//   }

//   Future<void> updateTransaksiFilter(String filter) async {
//     _transaksiFilter = filter;
//     await _loadTransaksi(reset: true);
//   }

//   Future<void> updateTransaksiSearch(String keyword) async {
//     _transaksiSearch = keyword;
//     await _loadTransaksi(reset: true);
//   }

//   Future<Map<String, dynamic>> loadDetailTransaksi(int transactionId) async {
//     final result = await DatabaseHelperNew.instance.laporan.getDetailTransaksi(
//       transactionId,
//     );
//     return result ?? {};
//   }

//   /// Khusus untuk screen "Semua Transaksi" — tanpa filter periode.
//   Future<void> loadAllTransaksi({bool reset = false}) async {
//     if (reset) {
//       _txOffset = 0;
//       _transaksiList = [];
//     }

//     _isTxLoading = true;
//     notifyListeners();

//     final result = await DatabaseHelperNew.instance.laporan.getAllTransaksiPage(
//       filter: _transaksiFilter,
//       search: _transaksiSearch,
//       limit: _txPageSize,
//       offset: _txOffset,
//     );

//     _hasMoreTransaksi = result.length > _txPageSize;
//     final data = _hasMoreTransaksi ? result.sublist(0, _txPageSize) : result;

//     if (reset) {
//       _transaksiList = List.from(data);
//     } else {
//       _transaksiList = [..._transaksiList, ...data];
//     }

//     _txOffset += data.length;
//     _isTxLoading = false;
//     notifyListeners();
//   }

//   // =======================================================================
//   // 7. FINANCIAL CLOSING (TUTUP BUKU)
//   // =======================================================================

//   Future<Map<String, dynamic>> preCekTutupBuku() async {
//     return await DatabaseHelperNew.instance.laporan.preCekTutupBuku(
//       _activePeriod.dari,
//       _activePeriod.sampai,
//     );
//   }

//   Future<bool> eksekusiTutupBuku() async {
//     if (!canTutupBuku) return false;

//     _isLoading = true;
//     notifyListeners();

//     try {
//       final laporan = DatabaseHelperNew.instance.laporan;
//       final stokSnapshot = await laporan.buildStokSnapshot();

//       // 🟢 Buat Snapshot JSON Permanen
//       final summaryMap = {
//         'top_products': _topProdukList,
//         'daily_summaries': _dailySummaries,
//       };
//       final summaryJson = jsonEncode(summaryMap);

//       await laporan.insertClosing(
//         year: _activePeriod.dari.year,
//         month: _activePeriod.dari.month,
//         ringkasan: _ringkasan,
//         stockSnapshotJson: stokSnapshot,
//         summaryJson: summaryJson, // 🟢 Kirim snapshot ke DB
//       );

//       // Refresh status agar UI langsung berubah menjadi (SUDAH DITUTUP)
//       await _cekStatusTutupBuku();
//       _isLoading = false;
//       notifyListeners();
//       return true;
//     } catch (e) {
//       _isLoading = false;
//       notifyListeners();
//       debugPrint('Error tutup buku: $e');
//       return false;
//     }
//   }

//   // =======================================================================
//   // 8. PHYSICAL AUDIT SYSTEM
//   // =======================================================================

//   Future<void> mulaiAudit() async {
//     _isLoading = true;
//     notifyListeners();

//     final laporan = DatabaseHelperNew.instance.laporan;
//     _activeAuditId = await laporan.mulaiAudit();
//     _activeAuditSession = {
//       'id': _activeAuditId,
//       'total_products': (await laporan.getAuditItems(_activeAuditId!)).length,
//       'status': 'in_progress',
//     };

//     await _loadAuditItems();
//     _isLoading = false;
//     notifyListeners();
//   }

//   Future<void> _loadAuditItems() async {
//     if (_activeAuditId == null) return;
//     _auditItems = await DatabaseHelperNew.instance.laporan.getAuditItems(
//       _activeAuditId!,
//     );
//   }

//   Future<void> submitCekProduk({
//     required int auditItemId,
//     required int productId,
//     required double qtySystem,
//     required double qtyPhysical,
//   }) async {
//     await DatabaseHelperNew.instance.laporan.submitCekProduk(
//       auditItemId: auditItemId,
//       productId: productId,
//       qtySystem: qtySystem,
//       qtyPhysical: qtyPhysical,
//       auditId: _activeAuditId!,
//     );

//     await _loadAuditItems();
//     notifyListeners();
//   }

//   Future<void> lewatiCekProduk(int auditItemId) async {
//     await DatabaseHelperNew.instance.laporan.lewatiCekProduk(
//       auditItemId,
//       _activeAuditId!,
//     );

//     await _loadAuditItems();
//     notifyListeners();
//   }

//   Future<void> markSelisihTertangani({
//     required int auditItemId,
//     required String penyebab,
//   }) async {
//     await DatabaseHelperNew.instance.laporan.markSelisihTertangani(
//       auditItemId,
//       penyebab,
//     );

//     await _loadAuditItems();
//     notifyListeners();
//   }

//   Future<void> selesaikanAudit() async {
//     if (_activeAuditId == null) return;

//     final laporan = DatabaseHelperNew.instance.laporan;
//     final totalLoss = await laporan.totalLossByAudit(_activeAuditId!);
//     await laporan.selesaikanAudit(_activeAuditId!, totalLoss);

//     _activeAuditId = null;
//     _activeAuditSession = null;
//     _auditItems = [];

//     await loadRiwayatAudit();
//     notifyListeners();
//   }

//   Future<void> loadRiwayatAudit() async {
//     _riwayatAudit = await DatabaseHelperNew.instance.laporan.riwayatAudit();
//     notifyListeners();
//   }

//   // =======================================================================
//   // 9. WHATSAPP EXPORT GENERATORS
//   // =======================================================================

//   String generateWaRingkasan() {
//     final period = _activePeriod.labelDisplay;
//     final closedLabel = _isPeriodClosed ? ' _(SUDAH DITUTUP)_' : '';

//     return '''*Laporan ${_isPeriodClosed ? 'Arsip ' : ''}$period*$closedLabel

// Omzet       : ${_formatRupiah(totalOmzet)}
// HPP         : ${_formatRupiah(totalHpp)}
// Laba Kotor  : ${_formatRupiah(labaKotor)}
// Bbn Rugi    : ${_formatRupiah(totalBebanKerugian)}
// ─────────────────────────
// Laba Bersih : ${_formatRupiah(labaBersih)}
// Margin      : ${marginPersen.toStringAsFixed(1)}%

// Transaksi   : $jumlahTransaksi
// Rata-rata   : ${_formatRupiah(rataRataTransaksi)}

// _Dikirim dari Kasir Digital Padeharang_''';
//   }

//   String generateWaDetail() {
//     final ringkasanText = generateWaRingkasan();
//     final txBuffer = StringBuffer();
//     txBuffer.writeln('\n*Detail Transaksi:*\n```');

//     for (final tx in _transaksiList.take(30)) {
//       final status = tx['status'] == 'voided' ? '[VOID]' : '';
//       final invoice = tx['invoice_number'].toString().split('-').last;
//       final jumlah = _formatRupiah((tx['total_amount'] as num).toDouble());
//       txBuffer.writeln('$invoice $jumlah $status');
//     }
//     if (_transaksiList.length > 30) {
//       txBuffer.writeln(
//         '... dan ${_transaksiList.length - 30} transaksi lainnya',
//       );
//     }
//     txBuffer.write('```');

//     return ringkasanText + txBuffer.toString();
//   }

//   // =======================================================================
//   // 10. PRIVATE UTILITIES
//   // =======================================================================

//   String _formatRupiah(num angka) {
//     return NumberFormat.currency(
//       locale: 'id_ID',
//       symbol: 'Rp ',
//       decimalDigits: 0,
//     ).format(angka);
//   }

//   static PeriodRange _buildPeriod(
//     PeriodFilter filter, {
//     int? bulan,
//     int? tahun,
//   }) {
//     final now = DateTime.now();

//     switch (filter) {
//       case PeriodFilter.hariIni:
//         return PeriodRange(
//           dari: DateTime(now.year, now.month, now.day, 0, 0, 0),
//           sampai: DateTime(now.year, now.month, now.day, 23, 59, 59),
//           tipe: filter,
//         );
//       case PeriodFilter.kemarin:
//         final kemarin = now.subtract(const Duration(days: 1));
//         return PeriodRange(
//           dari: DateTime(kemarin.year, kemarin.month, kemarin.day, 0, 0, 0),
//           sampai: DateTime(
//             kemarin.year,
//             kemarin.month,
//             kemarin.day,
//             23,
//             59,
//             59,
//           ),
//           tipe: filter,
//         );
//       case PeriodFilter.bulanan:
//         final b = bulan ?? now.month;
//         final t = tahun ?? now.year;
//         return PeriodRange(
//           dari: DateTime(t, b, 1, 0, 0, 0),
//           sampai: DateTime(t, b + 1, 0, 23, 59, 59),
//           tipe: filter,
//         );
//       case PeriodFilter.tahunan:
//         final t = tahun ?? now.year;
//         return PeriodRange(
//           dari: DateTime(t, 1, 1, 0, 0, 0),
//           sampai: DateTime(t, 12, 31, 23, 59, 59),
//           tipe: filter,
//         );
//       case PeriodFilter.custom:
//         return PeriodRange(
//           dari: DateTime(now.year, now.month, now.day),
//           sampai: DateTime(now.year, now.month, now.day, 23, 59, 59),
//           tipe: filter,
//         );
//     }
//   }

//   // Di LaporanController
//   void resetCustomRange() {
//     _customDari = null;
//     _customSampai = null;
//     // Opsional: atur _activePeriod ke default (misal hari ini) agar tidak ambigu
//     _activePeriod = _buildPeriod(PeriodFilter.custom);
//     notifyListeners();
//   }

//   // _________________ dari shift ------------------

//   // =======================================================================
//   // 11. EXPORT UTILITIES (AMBIL FULL DATA)
//   // =======================================================================

//   /// Mengambil semua transaksi tanpa terpotong paginasi khusus untuk keperluan Ekspor.
//   /// Tetap menghormati filter (Sukses/Void) dan pencarian yang sedang aktif.
//   // Future<List<Map<String, dynamic>>> getFullTransaksiForExport() async {
//   //   // Kita gunakan method getTransaksiPage yang sudah ada, tapi limitnya dibikin sangat besar
//   //   final result = await DatabaseHelperNew.instance.laporan.getTransaksiPage(
//   //     dari: _activePeriod.dari,
//   //     sampai: _activePeriod.sampai,
//   //     filter: _transaksiFilter,
//   //     search: _transaksiSearch,
//   //     limit: 999999, // Bypass limit
//   //     offset: 0,
//   //   );
//   //   return result;
//   // }

//   // =======================================================================
//   // 11. EXPORT UTILITIES (AMBIL FULL DATA & METADATA)
//   // =======================================================================

//   /// Mengumpulkan metadata resmi untuk Header Dokumen Ekspor (PDF/Excel)
//   Future<Map<String, dynamic>> getExportMetadata() async {
//     final now = DateTime.now();

//     // Format Waktu: DD/MM/YYYY HH:mm
//     final waktuCetak =
//         '${now.day.toString().padLeft(2, '0')}/'
//         '${now.month.toString().padLeft(2, '0')}/${now.year} '
//         '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

//     final statusLabel = _isPeriodClosed
//         ? 'ARSIP FINAL (Telah Tutup Buku)'
//         : 'Ongoing (Berjalan / Belum Tutup Buku)';

//     final storeSettings = await DatabaseHelperNew.instance.laporan
//         .getStoreSettings();

//     return {
//       'periode': _activePeriod.labelDisplay,
//       'waktu_cetak': waktuCetak,
//       'status_dokumen': statusLabel,
//       'is_closed': _isPeriodClosed,
//       'store_name': storeSettings['store_name'],
//       'store_address': storeSettings['store_address'],
//       'store_phone': storeSettings['store_phone'],
//     };
//   }

//   /// Mengambil data Transaksi BERSERTA item barangnya (Nested) untuk PDF & XLSX
//   Future<List<Map<String, dynamic>>> getFullTransaksiForExport() async {
//     String? statusFilter;
//     if (_transaksiFilter == 'Lunas') statusFilter = 'completed';
//     if (_transaksiFilter == 'Void') statusFilter = 'voided';

//     return await DatabaseHelperNew.instance.laporan.getFullTransactionData(
//       dari: _activePeriod.dari,
//       sampai: _activePeriod.sampai,
//       statusFilter: statusFilter,
//     );
//   }

//   /// Mengambil data Transaksi secara FLAT khusus untuk CSV Raw Data
//   Future<List<Map<String, dynamic>>> getFlatTransaksiForCsv() async {
//     return await DatabaseHelperNew.instance.laporan.exportTransaksiFlat(
//       dari: _activePeriod.dari,
//       sampai: _activePeriod.sampai,
//     );
//   }

//   // =======================================================================
//   // 🟢 EXPORT AUDIT & LOSS LOGS (TAMBAHAN UTAMA)
//   // =======================================================================

//   /// Mengambil daftar kerugian barang (loss_logs) untuk ekspor
//   Future<List<Map<String, dynamic>>> getLossLogsForExport() async {
//     return await DatabaseHelperNew.instance.laporan.getLossLogsForExport(
//       dari: _activePeriod.dari,
//       sampai: _activePeriod.sampai,
//     );
//   }

//   /// Mengambil riwayat sesi audit untuk ekspor
//   Future<List<Map<String, dynamic>>> getAuditSessionsForExport() async {
//     return await DatabaseHelperNew.instance.laporan.getAuditSessionsForExport(
//       dari: _activePeriod.dari,
//       sampai: _activePeriod.sampai,
//     );
//   }

//   /// Mengambil daftar koreksi stok (surplus/defisit) untuk ekspor
//   Future<List<Map<String, dynamic>>> getCorrectionLogsForExport() async {
//     return await DatabaseHelperNew.instance.laporan.getCorrectionLogsForExport(
//       dari: _activePeriod.dari,
//       sampai: _activePeriod.sampai,
//     );
//   }

//   /// Eksekusi Void Transaksi
//   Future<bool> voidTransaksi(int transactionId, String reason) async {
//     _isTxLoading = true;
//     notifyListeners();

//     try {
//       final success = await DatabaseHelperNew.instance.laporan.voidTransaksi(
//         transactionId: transactionId,
//         reason: reason,
//       );

//       if (success) {
//         // Reload daftar transaksi sesuai filter aktif agar UI otomatis berubah
//         await _loadTransaksi(reset: true);
//       } else {
//         _isTxLoading = false;
//         notifyListeners();
//       }

//       return success;
//     } catch (e) {
//       _isTxLoading = false;
//       notifyListeners();
//       debugPrint("Error voidTransaksi: $e");
//       return false;
//     }
//   }

//   /// Mengambil log koreksi transaksi void khusus untuk diekspor
//   Future<List<Map<String, dynamic>>> getVoidLogsForExport() async {
//     // 💡 Ambil dari getter/state periode aktif di controller Anda
//     final dari = _activePeriod.dari;
//     final sampai = _activePeriod.sampai;

//     return await DatabaseHelperNew.instance.laporan.getVoidLogsForExport(
//       dari: dari,
//       sampai: sampai,
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:convert';

import 'package:kasir_kecil/database/database_helper.dart';

// =======================================================================
// ENUM & MODEL HELPER
// =======================================================================

enum PeriodFilter { hariIni, kemarin, bulanan, tahunan, custom }

enum LaporanTab { ringkasan, transaksi, topProduk, trenMargin }

class PeriodRange {
  final DateTime dari;
  final DateTime sampai;
  final PeriodFilter tipe;

  PeriodRange({required this.dari, required this.sampai, required this.tipe});

  String get labelDisplay {
    switch (tipe) {
      case PeriodFilter.hariIni:
        return 'Hari ini';
      case PeriodFilter.kemarin:
        return 'Kemarin';
      case PeriodFilter.bulanan:
        return '${_bulanStr(dari.month)} ${dari.year}';
      case PeriodFilter.tahunan:
        return '${dari.year}';
      case PeriodFilter.custom:
        if (dari.year == sampai.year &&
            dari.month == sampai.month &&
            dari.day == sampai.day) {
          return _fmt(dari);
        }
        return '${_fmt(dari)} – ${_fmt(sampai)}';
    }
  }

  bool get isBulanan => tipe == PeriodFilter.bulanan;
  bool get isTahunan => tipe == PeriodFilter.tahunan;
  bool get isHarian =>
      tipe == PeriodFilter.hariIni || tipe == PeriodFilter.kemarin;

  bool get isTutupBukuEligible {
    final now = DateTime.now();
    if (tipe != PeriodFilter.bulanan) return false;
    return dari.year < now.year ||
        (dari.year == now.year && dari.month < now.month);
  }

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')} ${_bulanStr(d.month)} ${d.year}';

  String _bulanStr(int bulan) {
    const nama = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Ags',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return nama[bulan];
  }
}

// =======================================================================
// LAPORAN CONTROLLER
// =======================================================================

class LaporanController with ChangeNotifier {
  // =======================================================================
  // 1. STATE VARIABLES — LAPORAN PERIODIK
  // =======================================================================

  bool _isLoading = false;
  bool _isTxLoading = false;
  bool _isPeriodClosed = false;
  bool _hasMoreTransaksi = false;

  int _txOffset = 0;
  static const int _txPageSize = 20;
  int? _activeAuditId;

  String _transaksiFilter = 'Semua';
  String _transaksiSearch = '';

  DateTime? _customDari;
  DateTime? _customSampai;

  PeriodRange _activePeriod = _buildPeriod(PeriodFilter.hariIni);
  Map<String, dynamic> _ringkasan = {};
  Map<String, dynamic>? _closingData;
  Map<String, dynamic>? _activeAuditSession;

  List<Map<String, dynamic>> _chartData = [];
  List<Map<String, dynamic>> _trendMarginData = [];
  List<Map<String, dynamic>> _transaksiList = [];
  List<Map<String, dynamic>> _topProdukList = [];
  List<Map<String, dynamic>> _auditItems = [];
  List<Map<String, dynamic>> _riwayatAudit = [];
  List<Map<String, dynamic>> _peakHoursData = [];
  List<Map<String, dynamic>> _lowStockProducts = [];
  List<Map<String, dynamic>> _dailySummaries = [];
  List<Map<String, dynamic>> _monthlySummaries = [];

  // =======================================================================
  // 2. STATE VARIABLES — SHIFT/SESI
  // =======================================================================

  bool _isShiftLoading = false;
  bool _isShiftTxLoading = false;
  bool _hasMoreShiftTransaksi = false;

  Map<String, dynamic>? _sesiAktif;
  List<Map<String, dynamic>> _daftarSesi = [];

  Map<String, dynamic> _shiftRingkasan = {};
  List<Map<String, dynamic>> _shiftTopProdukList = [];
  List<Map<String, dynamic>> _shiftPeakHoursData = [];
  List<Map<String, dynamic>> _shiftTransaksiList = [];

  int _shiftTxOffset = 0;
  static const int _shiftTxPageSize = 20;
  String _shiftTransaksiFilter = 'Semua';
  String _shiftTransaksiSearch = '';

  // =======================================================================
  // 3. PUBLIC GETTERS — LAPORAN PERIODIK
  // =======================================================================

  bool get isLoading => _isLoading;
  bool get isTxLoading => _isTxLoading;
  bool get isPeriodClosed => _isPeriodClosed;
  bool get hasMoreTransaksi => _hasMoreTransaksi;

  String get transaksiFilter => _transaksiFilter;
  String get transaksiSearch => _transaksiSearch;

  DateTime? get customDari => _customDari;
  DateTime? get customSampai => _customSampai;

  PeriodRange get activePeriod => _activePeriod;
  Map<String, dynamic>? get closingData => _closingData;
  Map<String, dynamic>? get activeAuditSession => _activeAuditSession;
  int? get activeAuditId => _activeAuditId;

  Map<String, dynamic> get ringkasan => Map.unmodifiable(_ringkasan);
  List<Map<String, dynamic>> get chartData => List.unmodifiable(_chartData);
  List<Map<String, dynamic>> get trendMarginData =>
      List.unmodifiable(_trendMarginData);
  List<Map<String, dynamic>> get transaksiList =>
      List.unmodifiable(_transaksiList);
  List<Map<String, dynamic>> get topProdukList =>
      List.unmodifiable(_topProdukList);
  List<Map<String, dynamic>> get auditItems => List.unmodifiable(_auditItems);
  List<Map<String, dynamic>> get riwayatAudit =>
      List.unmodifiable(_riwayatAudit);
  List<Map<String, dynamic>> get peakHoursData =>
      List.unmodifiable(_peakHoursData);
  List<Map<String, dynamic>> get lowStockProducts =>
      List.unmodifiable(_lowStockProducts);
  List<Map<String, dynamic>> get dailySummaries =>
      List.unmodifiable(_dailySummaries);
  List<Map<String, dynamic>> get monthlySummaries =>
      List.unmodifiable(_monthlySummaries);

  // =======================================================================
  // 4. PUBLIC GETTERS — SHIFT/SESI
  // =======================================================================

  bool get isShiftLoading => _isShiftLoading;
  bool get isShiftTxLoading => _isShiftTxLoading;
  bool get hasMoreShiftTransaksi => _hasMoreShiftTransaksi;

  Map<String, dynamic>? get sesiAktif => _sesiAktif;
  List<Map<String, dynamic>> get daftarSesi => List.unmodifiable(_daftarSesi);

  Map<String, dynamic> get shiftRingkasan => Map.unmodifiable(_shiftRingkasan);
  List<Map<String, dynamic>> get shiftTopProdukList =>
      List.unmodifiable(_shiftTopProdukList);
  List<Map<String, dynamic>> get shiftPeakHoursData =>
      List.unmodifiable(_shiftPeakHoursData);
  List<Map<String, dynamic>> get shiftTransaksiList =>
      List.unmodifiable(_shiftTransaksiList);

  String get shiftTransaksiFilter => _shiftTransaksiFilter;
  String get shiftTransaksiSearch => _shiftTransaksiSearch;

  // ── Computed shift ───────────────────────────────────────────
  bool get hasSesi => _sesiAktif != null;
  bool get isSesiClosed => _sesiAktif?['status'] == 'closed';
  bool get isSesiOpen => _sesiAktif?['status'] == 'open';
  int get sesiAktifId => (_sesiAktif?['id'] as num?)?.toInt() ?? 0;

  String get labelSesi {
    if (_sesiAktif == null) return '-';
    final opened = DateTime.tryParse(
      _sesiAktif!['opened_at']?.toString() ?? '',
    );
    if (opened == null) return 'Sesi #$sesiAktifId';

    final bulan = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Ags',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final tgl = '${opened.day} ${bulan[opened.month]} ${opened.year}';
    final jam =
        '${opened.hour.toString().padLeft(2, '0')}:${opened.minute.toString().padLeft(2, '0')}';
    // final statusLabel = isSesiOpen ? '(Aktif)' : '';
    return '$tgl · $jam'.trim();
  }

  String labelUntukSesi(Map<String, dynamic> sesi) {
    final opened = DateTime.tryParse(sesi['opened_at']?.toString() ?? '');
    if (opened == null) return 'Sesi #${sesi['id']}';

    final bulan = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Ags',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final tgl =
        '${opened.day} ${bulan[opened.month]} · '
        '${opened.hour.toString().padLeft(2, '0')}:'
        '${opened.minute.toString().padLeft(2, '0')}';

    final status = sesi['status'] == 'open' ? ' 🟢' : '';
    final trx = (sesi['jumlah_transaksi'] as num?)?.toInt() ?? 0;
    return '$tgl ($trx trx)$status';
  }

  bool get adaSesiSebelumnya {
    if (_daftarSesi.isEmpty || _sesiAktif == null) return false;
    final idx = _daftarSesi.indexWhere(
      (s) => (s['id'] as num).toInt() == sesiAktifId,
    );
    return idx < _daftarSesi.length - 1;
  }

  bool get adaSesiSesudahnya {
    if (_daftarSesi.isEmpty || _sesiAktif == null) return false;
    final idx = _daftarSesi.indexWhere(
      (s) => (s['id'] as num).toInt() == sesiAktifId,
    );
    return idx > 0;
  }

  // ── Computed shift finansial ─────────────────────────────────
  double get shiftTotalOmzet =>
      (_shiftRingkasan['total_revenue'] as num?)?.toDouble() ?? 0.0;
  double get shiftLabaBersih =>
      (_shiftRingkasan['net_profit'] as num?)?.toDouble() ?? 0.0;
  double get shiftLabaKotor =>
      (_shiftRingkasan['gross_profit'] as num?)?.toDouble() ?? 0.0;
  double get shiftTotalHpp =>
      (_shiftRingkasan['total_hpp'] as num?)?.toDouble() ?? 0.0;
  double get shiftTotalLoss =>
      (_shiftRingkasan['total_loss'] as num?)?.toDouble() ?? 0.0;
  int get shiftJumlahTransaksi =>
      (_shiftRingkasan['total_transactions'] as num?)?.toInt() ?? 0;
  int get shiftJumlahVoid =>
      (_shiftRingkasan['total_void'] as num?)?.toInt() ?? 0;
  double get shiftRataRataTransaksi =>
      shiftJumlahTransaksi > 0 ? shiftTotalOmzet / shiftJumlahTransaksi : 0.0;
  double get shiftMarginPersen =>
      shiftTotalOmzet > 0 ? (shiftLabaBersih / shiftTotalOmzet) * 100 : 0.0;

  double get shiftModalAwalKas =>
      (_shiftRingkasan['modal_awal_kas'] as num?)?.toDouble() ?? 0.0;
  double? get shiftKasFisikAkhir =>
      (_shiftRingkasan['kas_fisik_akhir'] as num?)?.toDouble();
  double? get shiftEkspektasiKas =>
      (_shiftRingkasan['ekspektasi_kas'] as num?)?.toDouble();
  double? get shiftSelisihKas =>
      (_shiftRingkasan['selisih_kas'] as num?)?.toDouble();
  String? get shiftCatatanSelisih =>
      _shiftRingkasan['catatan_selisih']?.toString();
  String? get shiftCatatanHari => _shiftRingkasan['catatan_hari']?.toString();

  // =======================================================================
  // 5. COMPUTED GETTERS — LAPORAN PERIODIK
  // =======================================================================

  bool get canTutupBuku =>
      _activePeriod.isTutupBukuEligible && !_isPeriodClosed;
  bool get hasData => _ringkasan.isNotEmpty;
  bool get isCustomRangeReady => _customDari != null && _customSampai != null;

  double get totalOmzet =>
      (_ringkasan['total_revenue'] as num?)?.toDouble() ?? 0.0;
  double get labaBersih =>
      (_ringkasan['net_profit'] as num?)?.toDouble() ?? 0.0;
  double get labaKotor =>
      (_ringkasan['gross_profit'] as num?)?.toDouble() ?? 0.0;
  double get totalHpp => (_ringkasan['total_hpp'] as num?)?.toDouble() ?? 0.0;
  double get totalBebanKerugian =>
      (_ringkasan['total_loss'] as num?)?.toDouble() ?? 0.0;
  int get jumlahTransaksi =>
      (_ringkasan['total_transactions'] as num?)?.toInt() ?? 0;
  double get rataRataTransaksi =>
      jumlahTransaksi > 0 ? totalOmzet / jumlahTransaksi : 0.0;
  double get marginPersen =>
      totalOmzet > 0 ? (labaBersih / totalOmzet) * 100 : 0.0;

  int get auditItemsPending =>
      _auditItems.where((i) => i['status'] == 'pending').length;

  int get auditSelisihBelumTertangani {
    return _auditItems
        .where(
          (i) =>
              i['status'] == 'checked' &&
              (i['qty_diff'] as num? ?? 0) != 0 &&
              i['resolved'] == 0,
        )
        .length;
  }

  // =======================================================================
  // 6. INISIALISASI
  // =======================================================================

  Future<void> loadDataInit() async {
    await setPeriod(PeriodFilter.hariIni);
    await loadRiwayatAudit();
  }

  Future<void> loadShiftDataInit() async {
    _isShiftLoading = true;
    notifyListeners();

    try {
      _daftarSesi = await DatabaseHelperNew.instance.shift.getSemuaSesi();

      final sesi = await DatabaseHelperNew.instance.shift
          .getSesiAktifAtauTerakhir();

      if (sesi != null) {
        _sesiAktif = sesi;
        await _loadSemuaShiftData();
      }
    } catch (e) {
      debugPrint('LaporanController.loadShiftDataInit error: $e');
    } finally {
      _isShiftLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshDataAktif() async {
    await _loadSemuaData();
  }

  Future<void> refreshShiftDataAktif() async {
    if (_sesiAktif == null) return;
    await _loadSemuaShiftData();
  }

  // =======================================================================
  // 7. NAVIGASI PERIODE
  // =======================================================================

  Future<void> navigasiBulan(int delta) async {
    if (!_activePeriod.isBulanan) return;
    final current = _activePeriod.dari;
    int bulanBaru = current.month + delta;
    int tahunBaru = current.year;

    if (bulanBaru > 12) {
      bulanBaru = 1;
      tahunBaru++;
    } else if (bulanBaru < 1) {
      bulanBaru = 12;
      tahunBaru--;
    }

    await setPeriod(PeriodFilter.bulanan, bulan: bulanBaru, tahun: tahunBaru);
  }

  Future<void> navigasiTahun(int delta) async {
    if (!_activePeriod.isTahunan) return;
    final tahunBaru = _activePeriod.dari.year + delta;
    await setPeriod(PeriodFilter.tahunan, tahun: tahunBaru);
  }

  Future<void> setHarianSpesifik(DateTime tanggal) async {
    _activePeriod = PeriodRange(
      dari: DateTime(tanggal.year, tanggal.month, tanggal.day, 0, 0, 0),
      sampai: DateTime(tanggal.year, tanggal.month, tanggal.day, 23, 59, 59),
      tipe: PeriodFilter.custom,
    );
    await _loadSemuaData();
  }

  Future<void> setBulananSpesifik(int tahun, int bulan) async {
    await setPeriod(PeriodFilter.bulanan, tahun: tahun, bulan: bulan);
  }

  Future<void> setTahunanSpesifik(int tahun) async {
    await setPeriod(PeriodFilter.tahunan, tahun: tahun);
  }

  void setCustomDari(DateTime tanggal) {
    _customDari = tanggal;
    _customSampai = null;
    notifyListeners();
  }

  Future<void> setCustomSampai(DateTime tanggal) async {
    _customSampai = tanggal;
    notifyListeners();
  }

  Future<void> refreshCustomLaporan() async {
    if (_customDari == null || _customSampai == null) return;

    _activePeriod = PeriodRange(
      dari: _customDari!,
      sampai: DateTime(
        _customSampai!.year,
        _customSampai!.month,
        _customSampai!.day,
        23,
        59,
        59,
      ),
      tipe: PeriodFilter.custom,
    );
    await _loadSemuaData();
  }

  Future<void> setPeriod(PeriodFilter filter, {int? bulan, int? tahun}) async {
    if (filter == PeriodFilter.custom) {
      _activePeriod = _buildPeriod(filter, bulan: bulan, tahun: tahun);
      notifyListeners();
      return;
    }
    _activePeriod = _buildPeriod(filter, bulan: bulan, tahun: tahun);
    await _loadSemuaData();
  }

  void resetCustomRange() {
    _customDari = null;
    _customSampai = null;
    _activePeriod = _buildPeriod(PeriodFilter.custom);
    notifyListeners();
  }

  // =======================================================================
  // 8. NAVIGASI SESI/SHIFT
  // =======================================================================

  Future<void> pilihSesi(int sessionId) async {
    final sesi = _daftarSesi.firstWhere(
      (s) => (s['id'] as num).toInt() == sessionId,
      orElse: () => {},
    );
    if (sesi.isEmpty) return;

    _sesiAktif = sesi;
    await _loadSemuaShiftData();
  }

  Future<void> sesiSebelumnya() async {
    if (!adaSesiSebelumnya) return;
    final idx = _daftarSesi.indexWhere(
      (s) => (s['id'] as num).toInt() == sesiAktifId,
    );
    _sesiAktif = _daftarSesi[idx + 1];
    await _loadSemuaShiftData();
  }

  Future<void> sesiSesudahnya() async {
    if (!adaSesiSesudahnya) return;
    final idx = _daftarSesi.indexWhere(
      (s) => (s['id'] as num).toInt() == sesiAktifId,
    );
    _sesiAktif = _daftarSesi[idx - 1];
    await _loadSemuaShiftData();
  }

  // =======================================================================
  // 9. INTERNAL DATA LOADERS — LAPORAN PERIODIK
  // =======================================================================

  Future<void> _loadSemuaData() async {
    _isLoading = true;
    _ringkasan = {};
    _chartData = [];
    _trendMarginData = [];
    _transaksiList = [];
    _topProdukList = [];
    _peakHoursData = [];
    _lowStockProducts = [];
    _dailySummaries = [];
    _monthlySummaries = [];
    _txOffset = 0;
    notifyListeners();

    try {
      await _cekStatusTutupBuku();

      await Future.wait([
        _loadRingkasan(),
        _loadChartData(),
        _loadTrendMargin(),
        _loadTopProduk(),
        _loadPeakHours(),
        _loadLowStock(),
        _activePeriod.isTahunan
            ? _loadYearlySummaries()
            : _loadDailySummaries(),
        _loadTransaksi(reset: true),
      ]);
    } catch (e, stacktrace) {
      debugPrint('❌ ERROR LOAD LAPORAN: $e');
      debugPrint(stacktrace.toString());
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadRingkasan() async {
    final laporan = DatabaseHelperNew.instance.laporan;

    if (_activePeriod.isTahunan) {
      _ringkasan = await laporan.getYearlyRingkasan(_activePeriod.dari.year);
      _ringkasan['prev_omzet'] = 0;
      _ringkasan['show_comparison'] = false;
      return;
    }

    _ringkasan = await laporan.getRingkasan(
      dari: _activePeriod.dari,
      sampai: _activePeriod.sampai,
      isPeriodClosed: _isPeriodClosed,
      closingData: _closingData,
    );

    final settingValue = await DatabaseHelperNew.instance.setting.get(
      'show_period_comparison',
    );
    if (settingValue == '1') {
      final prevOmzet = await laporan.getOmzetPeriodeSebelumnya(
        isBulanan: _activePeriod.isBulanan,
        isHarian: _activePeriod.isHarian,
        dari: _activePeriod.dari,
      );
      _ringkasan['prev_omzet'] = prevOmzet;
      _ringkasan['show_comparison'] = true;
    } else {
      _ringkasan['prev_omzet'] = 0;
      _ringkasan['show_comparison'] = false;
    }
  }

  Future<void> _loadChartData() async {
    _chartData = await DatabaseHelperNew.instance.laporan.getChartData(
      dari: _activePeriod.dari,
      sampai: _activePeriod.sampai,
      isHarian: _activePeriod.isHarian,
      isBulananOrCustom:
          _activePeriod.isBulanan || _activePeriod.tipe == PeriodFilter.custom,
    );
  }

  Future<void> _loadTrendMargin() async {
    final raw = await DatabaseHelperNew.instance.laporan.getTrendMargin(
      dari: _activePeriod.dari,
      sampai: _activePeriod.sampai,
      isHarian: _activePeriod.isHarian,
    );

    _trendMarginData = raw.map((row) {
      double omzet = (row['omzet'] as num?)?.toDouble() ?? 0.0;
      double labaKotor = (row['laba_kotor'] as num?)?.toDouble() ?? 0.0;
      double margin = omzet > 0 ? (labaKotor / omzet) * 100 : 0.0;
      return {...row, 'margin_persen': margin};
    }).toList();
  }

  Future<void> _loadTopProduk() async {
    _topProdukList = await DatabaseHelperNew.instance.laporan.getTopProduk(
      dari: _activePeriod.dari,
      sampai: _activePeriod.sampai,
      isPeriodClosed: _isPeriodClosed,
      closingData: _closingData,
    );
  }

  Future<void> _loadDailySummaries() async {
    _dailySummaries = await DatabaseHelperNew.instance.laporan.getDailySummary(
      dari: _activePeriod.dari,
      sampai: _activePeriod.sampai,
      isPeriodClosed: _isPeriodClosed,
      closingData: _closingData,
    );
  }

  Future<void> _loadYearlySummaries() async {
    _monthlySummaries = await DatabaseHelperNew.instance.laporan
        .getYearlyMonthlySummaries(_activePeriod.dari.year);
  }

  Future<void> _loadPeakHours() async {
    _peakHoursData = await DatabaseHelperNew.instance.laporan.getPeakHours(
      dari: _activePeriod.dari,
      sampai: _activePeriod.sampai,
    );
  }

  Future<void> _loadLowStock() async {
    _lowStockProducts = await DatabaseHelperNew.instance.laporan
        .getLowStockProducts();
  }

  Future<void> _cekStatusTutupBuku() async {
    if (!_activePeriod.isBulanan) {
      _isPeriodClosed = false;
      _closingData = null;
      return;
    }

    _closingData = await DatabaseHelperNew.instance.laporan.getClosingData(
      _activePeriod.dari.year,
      _activePeriod.dari.month,
    );
    _isPeriodClosed = _closingData != null;
  }

  // =======================================================================
  // 10. INTERNAL DATA LOADERS — SHIFT/SESI
  // =======================================================================

  Future<void> _loadSemuaShiftData() async {
    if (_sesiAktif == null) return;

    _isShiftLoading = true;
    _shiftRingkasan = {};
    _shiftTopProdukList = [];
    _shiftPeakHoursData = [];
    _shiftTransaksiList = [];
    _shiftTxOffset = 0;
    notifyListeners();

    try {
      await Future.wait([
        _loadShiftRingkasan(),
        _loadShiftTopProduk(),
        _loadShiftPeakHours(),
        _loadShiftTransaksi(reset: true),
      ]);
    } catch (e) {
      debugPrint('LaporanController._loadSemuaShiftData error: $e');
    } finally {
      _isShiftLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadShiftRingkasan() async {
    _shiftRingkasan = await DatabaseHelperNew.instance.shift.getRingkasanSesi(
      _sesiAktif!,
    );
  }

  Future<void> _loadShiftTopProduk() async {
    _shiftTopProdukList = await DatabaseHelperNew.instance.shift
        .getTopProdukSesi(sesiAktifId, limit: 10);
  }

  Future<void> _loadShiftPeakHours() async {
    _shiftPeakHoursData = await DatabaseHelperNew.instance.shift
        .getPeakHoursSesi(sesiAktifId);
  }

  Future<void> _loadShiftTransaksi({bool reset = false}) async {
    if (reset) {
      _shiftTxOffset = 0;
      _shiftTransaksiList = [];
    }

    _isShiftTxLoading = true;
    notifyListeners();

    final result = await DatabaseHelperNew.instance.shift.getTransaksiSesi(
      sessionId: sesiAktifId,
      filter: _shiftTransaksiFilter,
      search: _shiftTransaksiSearch,
      limit: _shiftTxPageSize,
      offset: _shiftTxOffset,
    );

    _hasMoreShiftTransaksi = result.length > _shiftTxPageSize;
    final data = _hasMoreShiftTransaksi
        ? result.sublist(0, _shiftTxPageSize)
        : result;

    if (reset) {
      _shiftTransaksiList = List.from(data);
    } else {
      _shiftTransaksiList = [..._shiftTransaksiList, ...data];
    }

    _shiftTxOffset += data.length;
    _isShiftTxLoading = false;
    notifyListeners();
  }

  // =======================================================================
  // 11. FILTER TRANSAKSI — LAPORAN PERIODIK
  // =======================================================================

  Future<void> _loadTransaksi({bool reset = false}) async {
    if (reset) {
      _txOffset = 0;
      _transaksiList = [];
    }

    _isTxLoading = true;
    notifyListeners();

    DateTime? dariDate;
    DateTime? sampaiDate;

    if (_activePeriod.tipe != PeriodFilter.custom) {
      dariDate = _activePeriod.dari;
      sampaiDate = _activePeriod.sampai;
    }
    if (_transaksiFilter == 'Hari Ini') {
      final now = DateTime.now();
      dariDate = DateTime(now.year, now.month, now.day, 0, 0, 0);
      sampaiDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
    }

    final result = await DatabaseHelperNew.instance.laporan.getTransaksiPage(
      dari: dariDate,
      sampai: sampaiDate,
      filter: _transaksiFilter,
      search: _transaksiSearch,
      limit: _txPageSize,
      offset: _txOffset,
    );

    if (!hasListeners) return;

    _hasMoreTransaksi = result.length > _txPageSize;
    final data = _hasMoreTransaksi ? result.sublist(0, _txPageSize) : result;

    if (reset) {
      _transaksiList = List.from(data);
    } else {
      _transaksiList = [..._transaksiList, ...data];
    }

    _txOffset += data.length;
    _isTxLoading = false;
    notifyListeners();
  }

  Future<void> loadMoreTransaksi() async {
    if (!_hasMoreTransaksi || _isTxLoading) return;
    await _loadTransaksi();
  }

  Future<void> updateTransaksiFilter(String filter) async {
    _transaksiFilter = filter;
    await _loadTransaksi(reset: true);
  }

  Future<void> updateTransaksiSearch(String keyword) async {
    _transaksiSearch = keyword;
    await _loadTransaksi(reset: true);
  }

  Future<Map<String, dynamic>> loadDetailTransaksi(int transactionId) async {
    final result = await DatabaseHelperNew.instance.laporan.getDetailTransaksi(
      transactionId,
    );
    return result ?? {};
  }

  Future<void> loadAllTransaksi({bool reset = false}) async {
    if (reset) {
      _txOffset = 0;
      _transaksiList = [];
    }

    _isTxLoading = true;
    notifyListeners();

    final result = await DatabaseHelperNew.instance.laporan.getAllTransaksiPage(
      filter: _transaksiFilter,
      search: _transaksiSearch,
      limit: _txPageSize,
      offset: _txOffset,
    );

    _hasMoreTransaksi = result.length > _txPageSize;
    final data = _hasMoreTransaksi ? result.sublist(0, _txPageSize) : result;

    if (reset) {
      _transaksiList = List.from(data);
    } else {
      _transaksiList = [..._transaksiList, ...data];
    }

    _txOffset += data.length;
    _isTxLoading = false;
    notifyListeners();
  }

  // =======================================================================
  // 12. FILTER TRANSAKSI — SHIFT/SESI
  // =======================================================================

  Future<void> updateShiftTransaksiFilter(String filter) async {
    _shiftTransaksiFilter = filter;
    await _loadShiftTransaksi(reset: true);
  }

  Future<void> updateShiftTransaksiSearch(String keyword) async {
    _shiftTransaksiSearch = keyword;
    await _loadShiftTransaksi(reset: true);
  }

  Future<void> loadMoreShiftTransaksi() async {
    if (!_hasMoreShiftTransaksi || _isShiftTxLoading) return;
    await _loadShiftTransaksi();
  }

  // =======================================================================
  // 13. TUTUP BUKU BULANAN
  // =======================================================================

  Future<Map<String, dynamic>> preCekTutupBuku() async {
    return await DatabaseHelperNew.instance.laporan.preCekTutupBuku(
      _activePeriod.dari,
      _activePeriod.sampai,
    );
  }

  Future<bool> eksekusiTutupBuku() async {
    if (!canTutupBuku) return false;

    _isLoading = true;
    notifyListeners();

    try {
      final laporan = DatabaseHelperNew.instance.laporan;
      final stokSnapshot = await laporan.buildStokSnapshot();

      final summaryMap = {
        'top_products': _topProdukList,
        'daily_summaries': _dailySummaries,
      };
      final summaryJson = jsonEncode(summaryMap);

      await laporan.insertClosing(
        year: _activePeriod.dari.year,
        month: _activePeriod.dari.month,
        ringkasan: _ringkasan,
        stockSnapshotJson: stokSnapshot,
        summaryJson: summaryJson,
      );

      await _cekStatusTutupBuku();
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      debugPrint('Error tutup buku: $e');
      return false;
    }
  }

  // =======================================================================
  // 14. AUDIT STOK FISIK
  // =======================================================================

  Future<void> mulaiAudit() async {
    _isLoading = true;
    notifyListeners();

    final laporan = DatabaseHelperNew.instance.laporan;
    _activeAuditId = await laporan.mulaiAudit();
    _activeAuditSession = {
      'id': _activeAuditId,
      'total_products': (await laporan.getAuditItems(_activeAuditId!)).length,
      'status': 'in_progress',
    };

    await _loadAuditItems();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _loadAuditItems() async {
    if (_activeAuditId == null) return;
    _auditItems = await DatabaseHelperNew.instance.laporan.getAuditItems(
      _activeAuditId!,
    );
  }

  Future<void> submitCekProduk({
    required int auditItemId,
    required int productId,
    required double qtySystem,
    required double qtyPhysical,
  }) async {
    await DatabaseHelperNew.instance.laporan.submitCekProduk(
      auditItemId: auditItemId,
      productId: productId,
      qtySystem: qtySystem,
      qtyPhysical: qtyPhysical,
      auditId: _activeAuditId!,
    );

    await _loadAuditItems();
    notifyListeners();
  }

  Future<void> lewatiCekProduk(int auditItemId) async {
    await DatabaseHelperNew.instance.laporan.lewatiCekProduk(
      auditItemId,
      _activeAuditId!,
    );

    await _loadAuditItems();
    notifyListeners();
  }

  Future<void> markSelisihTertangani({
    required int auditItemId,
    required String penyebab,
  }) async {
    await DatabaseHelperNew.instance.laporan.markSelisihTertangani(
      auditItemId,
      penyebab,
    );

    await _loadAuditItems();
    notifyListeners();
  }

  Future<void> selesaikanAudit() async {
    if (_activeAuditId == null) return;

    final laporan = DatabaseHelperNew.instance.laporan;
    final totalLoss = await laporan.totalLossByAudit(_activeAuditId!);
    await laporan.selesaikanAudit(_activeAuditId!, totalLoss);

    _activeAuditId = null;
    _activeAuditSession = null;
    _auditItems = [];

    await loadRiwayatAudit();
    notifyListeners();
  }

  Future<void> loadRiwayatAudit() async {
    _riwayatAudit = await DatabaseHelperNew.instance.laporan.riwayatAudit();
    notifyListeners();
  }

  // =======================================================================
  // 15. VOID TRANSAKSI
  // =======================================================================

  Future<bool> voidTransaksi(int transactionId, String reason) async {
    _isTxLoading = true;
    notifyListeners();

    try {
      final success = await DatabaseHelperNew.instance.laporan.voidTransaksi(
        transactionId: transactionId,
        reason: reason,
      );

      if (success) {
        await _loadTransaksi(reset: true);
      } else {
        _isTxLoading = false;
        notifyListeners();
      }

      return success;
    } catch (e) {
      _isTxLoading = false;
      notifyListeners();
      debugPrint('Error voidTransaksi: $e');
      return false;
    }
  }

  // =======================================================================
  // 16. WHATSAPP EXPORT
  // =======================================================================

  String generateWaRingkasan() {
    final period = _activePeriod.labelDisplay;
    final closedLabel = _isPeriodClosed ? ' _(SUDAH DITUTUP)_' : '';

    return '''*Laporan ${_isPeriodClosed ? 'Arsip ' : ''}$period*$closedLabel

Omzet       : ${_formatRupiah(totalOmzet)}
HPP         : ${_formatRupiah(totalHpp)}
Laba Kotor  : ${_formatRupiah(labaKotor)}
Bbn Rugi    : ${_formatRupiah(totalBebanKerugian)}
─────────────────────────
Laba Bersih : ${_formatRupiah(labaBersih)}
Margin      : ${marginPersen.toStringAsFixed(1)}%

Transaksi   : $jumlahTransaksi
Rata-rata   : ${_formatRupiah(rataRataTransaksi)}


_Dikirim dari Kasir Digital Padeharang_''';
  }

  String generateWaDetail() {
    final ringkasanText = generateWaRingkasan();
    final txBuffer = StringBuffer();
    txBuffer.writeln('\n*Detail Transaksi:*\n```');

    for (final tx in _transaksiList.take(30)) {
      final status = tx['status'] == 'voided' ? '[VOID]' : '';
      final invoice = tx['invoice_number'].toString().split('-').last;
      final jumlah = _formatRupiah((tx['total_amount'] as num).toDouble());
      txBuffer.writeln('$invoice $jumlah $status');
    }
    if (_transaksiList.length > 30) {
      txBuffer.writeln(
        '... dan ${_transaksiList.length - 30} transaksi lainnya',
      );
    }
    txBuffer.write('```');

    return ringkasanText + txBuffer.toString();
  }

  // =======================================================================
  // 17. EXPORT UTILITIES
  // =======================================================================

  Future<Map<String, dynamic>> getExportMetadata() async {
    final now = DateTime.now();

    final waktuCetak =
        '${now.day.toString().padLeft(2, '0')}/'
        '${now.month.toString().padLeft(2, '0')}/${now.year} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    final statusLabel = _isPeriodClosed
        ? 'ARSIP FINAL (Telah Tutup Buku)'
        : 'Ongoing (Berjalan / Belum Tutup Buku)';

    final storeSettings = await DatabaseHelperNew.instance.laporan
        .getStoreSettings();

    return {
      'periode': _activePeriod.labelDisplay,
      'waktu_cetak': waktuCetak,
      'status_dokumen': statusLabel,
      'is_closed': _isPeriodClosed,
      'store_name': storeSettings['store_name'],
      'store_address': storeSettings['store_address'],
      'store_phone': storeSettings['store_phone'],
    };
  }

  Future<List<Map<String, dynamic>>> getFullTransaksiForExport() async {
    String? statusFilter;
    if (_transaksiFilter == 'Lunas') statusFilter = 'completed';
    if (_transaksiFilter == 'Void') statusFilter = 'voided';

    return await DatabaseHelperNew.instance.laporan.getFullTransactionData(
      dari: _activePeriod.dari,
      sampai: _activePeriod.sampai,
      statusFilter: statusFilter,
    );
  }

  Future<List<Map<String, dynamic>>> getFlatTransaksiForCsv() async {
    return await DatabaseHelperNew.instance.laporan.exportTransaksiFlat(
      dari: _activePeriod.dari,
      sampai: _activePeriod.sampai,
    );
  }

  Future<List<Map<String, dynamic>>> getLossLogsForExport() async {
    return await DatabaseHelperNew.instance.laporan.getLossLogsForExport(
      dari: _activePeriod.dari,
      sampai: _activePeriod.sampai,
    );
  }

  Future<List<Map<String, dynamic>>> getAuditSessionsForExport() async {
    return await DatabaseHelperNew.instance.laporan.getAuditSessionsForExport(
      dari: _activePeriod.dari,
      sampai: _activePeriod.sampai,
    );
  }

  Future<List<Map<String, dynamic>>> getCorrectionLogsForExport() async {
    return await DatabaseHelperNew.instance.laporan.getCorrectionLogsForExport(
      dari: _activePeriod.dari,
      sampai: _activePeriod.sampai,
    );
  }

  Future<List<Map<String, dynamic>>> getVoidLogsForExport() async {
    return await DatabaseHelperNew.instance.laporan.getVoidLogsForExport(
      dari: _activePeriod.dari,
      sampai: _activePeriod.sampai,
    );
  }

  // =======================================================================
  // 18. PRIVATE UTILITIES
  // =======================================================================

  String _formatRupiah(num angka) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(angka);
  }

  static PeriodRange _buildPeriod(
    PeriodFilter filter, {
    int? bulan,
    int? tahun,
  }) {
    final now = DateTime.now();

    switch (filter) {
      case PeriodFilter.hariIni:
        return PeriodRange(
          dari: DateTime(now.year, now.month, now.day, 0, 0, 0),
          sampai: DateTime(now.year, now.month, now.day, 23, 59, 59),
          tipe: filter,
        );
      case PeriodFilter.kemarin:
        final kemarin = now.subtract(const Duration(days: 1));
        return PeriodRange(
          dari: DateTime(kemarin.year, kemarin.month, kemarin.day, 0, 0, 0),
          sampai: DateTime(
            kemarin.year,
            kemarin.month,
            kemarin.day,
            23,
            59,
            59,
          ),
          tipe: filter,
        );
      case PeriodFilter.bulanan:
        final b = bulan ?? now.month;
        final t = tahun ?? now.year;
        return PeriodRange(
          dari: DateTime(t, b, 1, 0, 0, 0),
          sampai: DateTime(t, b + 1, 0, 23, 59, 59),
          tipe: filter,
        );
      case PeriodFilter.tahunan:
        final t = tahun ?? now.year;
        return PeriodRange(
          dari: DateTime(t, 1, 1, 0, 0, 0),
          sampai: DateTime(t, 12, 31, 23, 59, 59),
          tipe: filter,
        );
      case PeriodFilter.custom:
        return PeriodRange(
          dari: DateTime(now.year, now.month, now.day),
          sampai: DateTime(now.year, now.month, now.day, 23, 59, 59),
          tipe: filter,
        );
    }
  }
}
