import 'package:flutter/material.dart';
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

class LaporanController extends ChangeNotifier {
  // =======================================================================
  // 1. STATE VARIABLES (PRIVATE)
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

  // =======================================================================
  // 2. PUBLIC GETTERS (READ-ONLY)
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

  // =======================================================================
  // 3. COMPUTED STATE (LOGICAL GETTERS)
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
  // 4. PERIOD NAVIGATION & INITIALIZATION
  // =======================================================================

  Future<void> loadDataInit() async {
    await setPeriod(PeriodFilter.hariIni);
    await loadRiwayatAudit();
  }

  /// Muat ulang data untuk periode/filter yang SEDANG AKTIF saat ini.
  /// Beda dari loadDataInit() — method ini TIDAK mengubah _activePeriod,
  /// cocok dipakai untuk refresh manual (swipe) maupun auto-refresh berkala.
  Future<void> refreshDataAktif() async {
    await _loadSemuaData();
  }

  // Future<void> setPeriod(PeriodFilter filter, {int? bulan, int? tahun}) async {
  //   _activePeriod = _buildPeriod(filter, bulan: bulan, tahun: tahun);
  //   await _loadSemuaData();
  // }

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

  void setCustomDari(DateTime tanggal) {
    _customDari = tanggal;
    _customSampai = null;
    notifyListeners();
  }

  // 1. Ubah setCustomSampai agar tidak langsung memuat data
  Future<void> setCustomSampai(DateTime tanggal) async {
    _customSampai = tanggal;
    notifyListeners();
    // Hapus panggilan _loadSemuaData() di sini
  }

  // 3. Tambahkan method untuk refresh custom laporan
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

  // 4. (Opsional) Ubah setPeriod untuk custom agar tidak membuat periode default
  Future<void> setPeriod(PeriodFilter filter, {int? bulan, int? tahun}) async {
    if (filter == PeriodFilter.custom) {
      // Jika custom, kita tidak langsung memuat data, biarkan user pilih dulu
      _activePeriod = _buildPeriod(
        filter,
        bulan: bulan,
        tahun: tahun,
      ); // tetap default, tapi nanti di-refresh di refreshCustomLaporan
      notifyListeners();
      return;
    }
    _activePeriod = _buildPeriod(filter, bulan: bulan, tahun: tahun);

    // Wajib muat ulang semua data database berdasarkan rentang tanggal periode baru
    await _loadSemuaData();
    // ... kode yang sudah ada untuk filter lain
  }

  // Dan di setPeriod, untuk custom, kita biarkan _activePeriod diatur di refreshCustomLaporan
  // atau kita ubah _buildPeriod untuk custom agar tidak menggunakan now.

  // =======================================================================
  // 5. INTERNAL DATA LOADERS
  // =======================================================================

  Future<void> _loadSemuaData() async {
    _isLoading = true;
    _ringkasan = {};
    _chartData = [];
    _trendMarginData = [];
    _transaksiList = [];
    _topProdukList = [];
    _txOffset = 0;
    notifyListeners();

    await Future.wait([
      _loadRingkasan(),
      _loadChartData(),
      _loadTrendMargin(),
      _loadTopProduk(),
      _loadTransaksi(reset: true),
      _cekStatusTutupBuku(),
    ]);

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _loadRingkasan() async {
    final laporan = DatabaseHelperNew.instance.laporan;

    _ringkasan = await laporan.getRingkasan(
      dari: _activePeriod.dari,
      sampai: _activePeriod.sampai,
      isPeriodClosed: _isPeriodClosed,
      closingData: _closingData,
    );

    // Ambil perbandingan omzet periode sebelumnya jika diaktifkan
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
    );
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
  // 6. TRANSACTIONS PIPELINE & PAGINATION
  // =======================================================================

  Future<void> _loadTransaksi({bool reset = false}) async {
    if (reset) {
      _txOffset = 0;
      _transaksiList = [];
    }

    _isTxLoading = true;
    notifyListeners();

    final result = await DatabaseHelperNew.instance.laporan.getTransaksiPage(
      dari: _activePeriod.dari,
      sampai: _activePeriod.sampai,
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

  /// Khusus untuk screen "Semua Transaksi" — tanpa filter periode.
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
  // 7. FINANCIAL CLOSING (TUTUP BUKU)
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
      await laporan.insertClosing(
        year: _activePeriod.dari.year,
        month: _activePeriod.dari.month,
        ringkasan: _ringkasan,
        stockSnapshotJson: stokSnapshot,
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
  // 8. PHYSICAL AUDIT SYSTEM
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
  // 9. WHATSAPP EXPORT GENERATORS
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
  // 10. PRIVATE UTILITIES
  // =======================================================================

  String _formatRupiah(double angka) {
    if (angka >= 1000000)
      return 'Rp ${(angka / 1000000).toStringAsFixed(1)} jt';
    if (angka >= 1000) return 'Rp ${(angka / 1000).toStringAsFixed(0)}rb';
    return 'Rp ${angka.toStringAsFixed(0)}';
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

  // Di LaporanController
  void resetCustomRange() {
    _customDari = null;
    _customSampai = null;
    // Opsional: atur _activePeriod ke default (misal hari ini) agar tidak ambigu
    _activePeriod = _buildPeriod(PeriodFilter.custom);
    notifyListeners();
  }

  // =======================================================================
  // 11. EXPORT UTILITIES (AMBIL FULL DATA)
  // =======================================================================

  /// Mengambil semua transaksi tanpa terpotong paginasi khusus untuk keperluan Ekspor.
  /// Tetap menghormati filter (Sukses/Void) dan pencarian yang sedang aktif.
  Future<List<Map<String, dynamic>>> getFullTransaksiForExport() async {
    // Kita gunakan method getTransaksiPage yang sudah ada, tapi limitnya dibikin sangat besar
    final result = await DatabaseHelperNew.instance.laporan.getTransaksiPage(
      dari: _activePeriod.dari,
      sampai: _activePeriod.sampai,
      filter: _transaksiFilter,
      search: _transaksiSearch,
      limit: 999999, // Bypass limit
      offset: 0,
    );
    return result;
  }
}
