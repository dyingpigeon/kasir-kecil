// lib/controllers/shift_controller.dart

import 'package:flutter/material.dart';
import 'package:kasir_kecil/database/database_helper.dart';

class ShiftController extends ChangeNotifier {
  // ═══════════════════════════════════════════════════════════════
  // 1. STATE
  // ═══════════════════════════════════════════════════════════════

  bool _isLoading = false;
  bool _isTxLoading = false;
  bool _hasMoreTransaksi = false;

  // Sesi yang sedang ditampilkan
  Map<String, dynamic>? _sesiAktif;

  // Daftar semua sesi untuk dropdown
  List<Map<String, dynamic>> _daftarSesi = [];

  // Data laporan
  Map<String, dynamic> _ringkasan = {};
  List<Map<String, dynamic>> _topProdukList = [];
  List<Map<String, dynamic>> _peakHoursData = [];
  List<Map<String, dynamic>> _transaksiList = [];

  // Paginasi transaksi
  int _txOffset = 0;
  static const int _txPageSize = 20;
  String _transaksiFilter = 'Semua';
  String _transaksiSearch = '';

  // ═══════════════════════════════════════════════════════════════
  // 2. GETTERS
  // ═══════════════════════════════════════════════════════════════

  bool get isLoading => _isLoading;
  bool get isTxLoading => _isTxLoading;
  bool get hasMoreTransaksi => _hasMoreTransaksi;

  Map<String, dynamic>? get sesiAktif => _sesiAktif;
  List<Map<String, dynamic>> get daftarSesi => List.unmodifiable(_daftarSesi);

  Map<String, dynamic> get ringkasan => Map.unmodifiable(_ringkasan);
  List<Map<String, dynamic>> get topProdukList =>
      List.unmodifiable(_topProdukList);
  List<Map<String, dynamic>> get peakHoursData =>
      List.unmodifiable(_peakHoursData);
  List<Map<String, dynamic>> get transaksiList =>
      List.unmodifiable(_transaksiList);

  String get transaksiFilter => _transaksiFilter;
  String get transaksiSearch => _transaksiSearch;

  // ── Computed ──────────────────────────────────────────────────
  bool get hasSesi => _sesiAktif != null;
  bool get isSesiClosed => _sesiAktif?['status'] == 'closed';
  bool get isSesiOpen => _sesiAktif?['status'] == 'open';

  int get sesiAktifId => (_sesiAktif?['id'] as num?)?.toInt() ?? 0;

  /// Label untuk header — tampilkan tanggal dan jam buka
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

    final statusLabel = isSesiOpen ? '(Aktif)' : '';
    return '$tgl · $jam $statusLabel'.trim();
  }

  /// Label singkat untuk dropdown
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

  /// Apakah bisa navigasi ke sesi sebelumnya
  bool get adaSesiSebelumnya {
    if (_daftarSesi.isEmpty || _sesiAktif == null) return false;
    final idx = _daftarSesi.indexWhere(
      (s) => (s['id'] as num).toInt() == sesiAktifId,
    );
    return idx < _daftarSesi.length - 1;
  }

  /// Apakah bisa navigasi ke sesi sesudahnya
  bool get adaSesiSesudahnya {
    if (_daftarSesi.isEmpty || _sesiAktif == null) return false;
    final idx = _daftarSesi.indexWhere(
      (s) => (s['id'] as num).toInt() == sesiAktifId,
    );
    return idx > 0;
  }

  // ═══════════════════════════════════════════════════════════════
  // 3. INISIALISASI
  // ═══════════════════════════════════════════════════════════════

  Future<void> loadDataInit() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Load daftar sesi untuk dropdown
      _daftarSesi = await DatabaseHelperNew.instance.shift.getSemuaSesi();

      // Auto-load sesi aktif atau terakhir
      final sesi = await DatabaseHelperNew.instance.shift
          .getSesiAktifAtauTerakhir();

      if (sesi != null) {
        _sesiAktif = sesi;
        await _loadSemuaData();
      }
    } catch (e) {
      debugPrint('ShiftController.loadDataInit error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshDataAktif() async {
    if (_sesiAktif == null) return;
    await _loadSemuaData();
  }

  // ═══════════════════════════════════════════════════════════════
  // 4. NAVIGASI SESI
  // ═══════════════════════════════════════════════════════════════

  /// Pilih sesi dari dropdown
  Future<void> pilihSesi(int sessionId) async {
    final sesi = _daftarSesi.firstWhere(
      (s) => (s['id'] as num).toInt() == sessionId,
      orElse: () => {},
    );
    if (sesi.isEmpty) return;

    _sesiAktif = sesi;
    await _loadSemuaData();
  }

  /// Navigasi ke sesi sebelumnya (lebih lama)
  Future<void> sesiSebelumnya() async {
    if (!adaSesiSebelumnya) return;
    final idx = _daftarSesi.indexWhere(
      (s) => (s['id'] as num).toInt() == sesiAktifId,
    );
    _sesiAktif = _daftarSesi[idx + 1];
    await _loadSemuaData();
  }

  /// Navigasi ke sesi sesudahnya (lebih baru)
  Future<void> sesiSesudahnya() async {
    if (!adaSesiSesudahnya) return;
    final idx = _daftarSesi.indexWhere(
      (s) => (s['id'] as num).toInt() == sesiAktifId,
    );
    _sesiAktif = _daftarSesi[idx - 1];
    await _loadSemuaData();
  }

  // ═══════════════════════════════════════════════════════════════
  // 5. INTERNAL DATA LOADERS
  // ═══════════════════════════════════════════════════════════════

  Future<void> _loadSemuaData() async {
    if (_sesiAktif == null) return;

    _isLoading = true;
    _ringkasan = {};
    _topProdukList = [];
    _peakHoursData = [];
    _transaksiList = [];
    _txOffset = 0;
    notifyListeners();

    try {
      await Future.wait([
        _loadRingkasan(),
        _loadTopProduk(),
        _loadPeakHours(),
        _loadTransaksi(reset: true),
      ]);
    } catch (e) {
      debugPrint('ShiftController._loadSemuaData error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadRingkasan() async {
    _ringkasan = await DatabaseHelperNew.instance.shift.getRingkasanSesi(
      _sesiAktif!,
    );
  }

  Future<void> _loadTopProduk() async {
    _topProdukList = await DatabaseHelperNew.instance.shift.getTopProdukSesi(
      sesiAktifId,
      limit: 10,
    );
  }

  Future<void> _loadPeakHours() async {
    _peakHoursData = await DatabaseHelperNew.instance.shift.getPeakHoursSesi(
      sesiAktifId,
    );
  }

  Future<void> _loadTransaksi({bool reset = false}) async {
    if (reset) {
      _txOffset = 0;
      _transaksiList = [];
    }

    _isTxLoading = true;
    notifyListeners();

    final result = await DatabaseHelperNew.instance.shift.getTransaksiSesi(
      sessionId: sesiAktifId,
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

  // ═══════════════════════════════════════════════════════════════
  // 6. FILTER TRANSAKSI
  // ═══════════════════════════════════════════════════════════════

  Future<void> updateTransaksiFilter(String filter) async {
    _transaksiFilter = filter;
    await _loadTransaksi(reset: true);
  }

  Future<void> updateTransaksiSearch(String keyword) async {
    _transaksiSearch = keyword;
    await _loadTransaksi(reset: true);
  }

  Future<void> loadMoreTransaksi() async {
    if (!_hasMoreTransaksi || _isTxLoading) return;
    await _loadTransaksi();
  }

  // ═══════════════════════════════════════════════════════════════
  // 7. COMPUTED GETTERS FINANSIAL
  // ═══════════════════════════════════════════════════════════════

  double get totalOmzet =>
      (_ringkasan['total_revenue'] as num?)?.toDouble() ?? 0.0;
  double get labaBersih =>
      (_ringkasan['net_profit'] as num?)?.toDouble() ?? 0.0;
  double get labaKotor =>
      (_ringkasan['gross_profit'] as num?)?.toDouble() ?? 0.0;
  double get totalHpp => (_ringkasan['total_hpp'] as num?)?.toDouble() ?? 0.0;
  double get totalLoss => (_ringkasan['total_loss'] as num?)?.toDouble() ?? 0.0;
  int get jumlahTransaksi =>
      (_ringkasan['total_transactions'] as num?)?.toInt() ?? 0;
  int get jumlahVoid => (_ringkasan['total_void'] as num?)?.toInt() ?? 0;
  double get rataRataTransaksi =>
      jumlahTransaksi > 0 ? totalOmzet / jumlahTransaksi : 0.0;
  double get marginPersen =>
      totalOmzet > 0 ? (labaBersih / totalOmzet) * 100 : 0.0;

  // Info kas
  double get modalAwalKas =>
      (_ringkasan['modal_awal_kas'] as num?)?.toDouble() ?? 0.0;
  double? get kasFisikAkhir =>
      (_ringkasan['kas_fisik_akhir'] as num?)?.toDouble();
  double? get ekspektasiKas =>
      (_ringkasan['ekspektasi_kas'] as num?)?.toDouble();
  double? get selisihKas => (_ringkasan['selisih_kas'] as num?)?.toDouble();
  String? get catatanSelisih => _ringkasan['catatan_selisih']?.toString();
  String? get catatanHari => _ringkasan['catatan_hari']?.toString();
}
