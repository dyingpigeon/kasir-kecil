import 'package:flutter/material.dart';
import 'package:kasir_kecil/database/database_helper_new.dart';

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

  // Untuk cek apakah periode ini sudah bisa ditutup buku
  // (hanya periode bulanan penuh di masa lalu)
  bool get isTutupBukuEligible {
    if (tipe != PeriodFilter.bulanan) return false;
    final now = DateTime.now();
    // Bulan harus sudah lewat (bukan bulan berjalan)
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
  // 1. STATE & GETTER UTAMA
  // =======================================================================
  bool _isLoading = false;
  bool _isTxLoading = false;

  // Filter periode aktif
  PeriodRange _activePeriod = _buildPeriod(PeriodFilter.hariIni);

  // State custom date picker
  DateTime? _customDari;
  DateTime? _customSampai;

  // Data ringkasan keuangan
  Map<String, dynamic> _ringkasan = {};

  // Data grafik
  List<Map<String, dynamic>> _chartData = []; // omzet per hari/bulan
  List<Map<String, dynamic>> _trendMarginData = []; // margin per hari

  // Data transaksi
  List<Map<String, dynamic>> _transaksiList = [];
  String _transaksiFilter = 'Semua'; // Semua, Lunas, Void
  String _transaksiSearch = '';
  bool _hasMoreTransaksi = false;
  static const int _txPageSize = 20;
  int _txOffset = 0;

  // Data top produk
  List<Map<String, dynamic>> _topProdukList = [];

  // State tutup buku
  bool _isPeriodClosed = false;
  Map<String, dynamic>? _closingData; // data tutup buku jika sudah ditutup

  // State audit — untuk alur dari laporan
  int? _activeAuditId;
  List<Map<String, dynamic>> _auditItems = [];
  Map<String, dynamic>? _activeAuditSession;
  List<Map<String, dynamic>> _riwayatAudit = [];

  // Getters
  bool get isLoading => _isLoading;
  bool get isTxLoading => _isTxLoading;
  PeriodRange get activePeriod => _activePeriod;
  DateTime? get customDari => _customDari;
  DateTime? get customSampai => _customSampai;
  Map<String, dynamic> get ringkasan => Map.unmodifiable(_ringkasan);
  List<Map<String, dynamic>> get chartData => List.unmodifiable(_chartData);
  List<Map<String, dynamic>> get trendMarginData =>
      List.unmodifiable(_trendMarginData);
  List<Map<String, dynamic>> get transaksiList =>
      List.unmodifiable(_transaksiList);
  String get transaksiFilter => _transaksiFilter;
  String get transaksiSearch => _transaksiSearch;
  bool get hasMoreTransaksi => _hasMoreTransaksi;
  List<Map<String, dynamic>> get topProdukList =>
      List.unmodifiable(_topProdukList);
  bool get isPeriodClosed => _isPeriodClosed;
  Map<String, dynamic>? get closingData => _closingData;
  int? get activeAuditId => _activeAuditId;
  List<Map<String, dynamic>> get auditItems => List.unmodifiable(_auditItems);
  Map<String, dynamic>? get activeAuditSession => _activeAuditSession;
  List<Map<String, dynamic>> get riwayatAudit =>
      List.unmodifiable(_riwayatAudit);

  // =======================================================================
  // 2. COMPUTED STATE
  // =======================================================================

  /// Apakah periode ini memenuhi syarat tutup buku
  bool get canTutupBuku =>
      _activePeriod.isTutupBukuEligible && !_isPeriodClosed;

  /// Apakah ada data di periode ini
  bool get hasData => _ringkasan.isNotEmpty;

  /// Total omzet — angka besar di atas halaman laporan
  double get totalOmzet =>
      (_ringkasan['total_revenue'] as num?)?.toDouble() ?? 0.0;

  /// Laba bersih = laba kotor - beban kerugian
  double get labaBersih =>
      (_ringkasan['net_profit'] as num?)?.toDouble() ?? 0.0;

  /// Laba kotor
  double get labaKotor =>
      (_ringkasan['gross_profit'] as num?)?.toDouble() ?? 0.0;

  /// HPP total
  double get totalHpp => (_ringkasan['total_hpp'] as num?)?.toDouble() ?? 0.0;

  /// Beban kerugian (rusak + hilang)
  double get totalBebanKerugian =>
      (_ringkasan['total_loss'] as num?)?.toDouble() ?? 0.0;

  /// Jumlah transaksi
  int get jumlahTransaksi =>
      (_ringkasan['total_transactions'] as num?)?.toInt() ?? 0;

  /// Rata-rata nilai transaksi
  double get rataRataTransaksi =>
      jumlahTransaksi > 0 ? totalOmzet / jumlahTransaksi : 0.0;

  /// Margin bersih dalam persen
  double get marginPersen =>
      totalOmzet > 0 ? (labaBersih / totalOmzet) * 100 : 0.0;

  /// Apakah custom date range sudah lengkap (dari + sampai sudah dipilih)
  bool get isCustomRangeReady => _customDari != null && _customSampai != null;

  /// Jumlah audit items yang belum diselesaikan
  int get auditItemsPending =>
      _auditItems.where((i) => i['status'] == 'pending').length;

  /// Jumlah audit items dengan selisih yang belum ditangani
  int get auditSelisihBelumTertangani => _auditItems
      .where(
        (i) =>
            i['status'] == 'checked' &&
            (i['qty_diff'] as num? ?? 0) != 0 &&
            i['resolved'] == 0,
      )
      .length;

  // =======================================================================
  // 3. INISIALISASI & LOAD DATA UTAMA
  // =======================================================================

  /// Entry point — dipanggil saat tab laporan dibuka
  Future<void> loadDataInit() async {
    await setPeriod(PeriodFilter.hariIni);
    await loadRiwayatAudit();
  }

  /// Ganti periode dan reload semua data laporan
  Future<void> setPeriod(PeriodFilter filter, {int? bulan, int? tahun}) async {
    _activePeriod = _buildPeriod(filter, bulan: bulan, tahun: tahun);
    await _loadSemuaData();
  }

  /// Navigasi bulan prev/next (hanya untuk filter bulanan)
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

  /// Navigasi tahun prev/next (hanya untuk filter tahunan)
  Future<void> navigasiTahun(int delta) async {
    if (!_activePeriod.isTahunan) return;
    final tahunBaru = _activePeriod.dari.year + delta;
    await setPeriod(PeriodFilter.tahunan, tahun: tahunBaru);
  }

  /// Set tanggal dari untuk custom range
  void setCustomDari(DateTime tanggal) {
    _customDari = tanggal;
    _customSampai = null; // Reset sampai jika dari berubah
    notifyListeners();
  }

  /// Set tanggal sampai dan terapkan custom range
  Future<void> setCustomSampai(DateTime tanggal) async {
    _customSampai = tanggal;
    notifyListeners();

    if (_customDari != null) {
      _activePeriod = PeriodRange(
        dari: _customDari!,
        sampai: DateTime(tanggal.year, tanggal.month, tanggal.day, 23, 59, 59),
        tipe: PeriodFilter.custom,
      );
      await _loadSemuaData();
    }
  }

  // =======================================================================
  // 4. LOAD DATA INTERNAL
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

  /// Ringkasan keuangan periode: omzet, hpp, laba kotor, beban, laba bersih
  Future<void> _loadRingkasan() async {
    final db = await DatabaseHelperNew.instance.database;
    final dari = _activePeriod.dari
        .toIso8601String()
        .replaceAll('T', ' ')
        .substring(0, 19);
    final sampai = _activePeriod.sampai
        .toIso8601String()
        .replaceAll('T', ' ')
        .substring(0, 19);

    // Jika periode sudah tutup buku, ambil dari daily_closings
    if (_isPeriodClosed && _closingData != null) {
      _ringkasan = Map.from(_closingData!);
      return;
    }

    // Omzet dan HPP dari transaksi completed
    final txData = await db.rawQuery(
      '''
      SELECT 
        COUNT(*) as total_transactions,
        COALESCE(SUM(total_amount), 0) as total_revenue,
        COALESCE(SUM(total_hpp), 0) as total_hpp,
        COALESCE(SUM(gross_profit), 0) as gross_profit
      FROM transactions
      WHERE status = 'completed'
        AND created_at >= ? AND created_at <= ?
    ''',
      [dari, sampai],
    );

    // Beban kerugian dari loss_logs
    final lossData = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(total_loss), 0) as total_loss
      FROM loss_logs
      WHERE created_at >= ? AND created_at <= ?
    ''',
      [dari, sampai],
    );

    double totalRevenue =
        (txData.first['total_revenue'] as num?)?.toDouble() ?? 0.0;
    double totalHpp = (txData.first['total_hpp'] as num?)?.toDouble() ?? 0.0;
    double grossProfit =
        (txData.first['gross_profit'] as num?)?.toDouble() ?? 0.0;
    double totalLoss =
        (lossData.first['total_loss'] as num?)?.toDouble() ?? 0.0;

    // Perbandingan periode sebelumnya (dari app_settings toggle)
    final setting = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: ['show_period_comparison'],
    );
    bool showComparison =
        setting.isNotEmpty && setting.first['value'].toString() == '1';

    double prevOmzet = 0;
    if (showComparison) {
      prevOmzet = await _getOmzetPeriodeSebelumnya();
    }

    _ringkasan = {
      'total_transactions': txData.first['total_transactions'],
      'total_revenue': totalRevenue,
      'total_hpp': totalHpp,
      'gross_profit': grossProfit,
      'total_loss': totalLoss,
      'net_profit': grossProfit - totalLoss,
      'prev_omzet': prevOmzet,
      'show_comparison': showComparison,
    };
  }

  /// Data grafik — per jam (harian), per hari (bulanan), per bulan (tahunan)
  Future<void> _loadChartData() async {
    final db = await DatabaseHelperNew.instance.database;
    final dari = _activePeriod.dari
        .toIso8601String()
        .replaceAll('T', ' ')
        .substring(0, 19);
    final sampai = _activePeriod.sampai
        .toIso8601String()
        .replaceAll('T', ' ')
        .substring(0, 19);

    String groupBy;
    String labelFormat;

    if (_activePeriod.isHarian) {
      // Per hari saja — tampilkan daftar transaksi langsung, tidak perlu grafik
      _chartData = [];
      return;
    } else if (_activePeriod.isBulanan ||
        _activePeriod.tipe == PeriodFilter.custom) {
      groupBy = "strftime('%Y-%m-%d', created_at)";
      labelFormat = '%d';
    } else {
      // Tahunan
      groupBy = "strftime('%Y-%m', created_at)";
      labelFormat = '%m';
    }

    _chartData = await db.rawQuery(
      '''
      SELECT 
        $groupBy as label,
        COALESCE(SUM(total_amount), 0) as omzet,
        COALESCE(SUM(gross_profit), 0) as laba_kotor
      FROM transactions
      WHERE status = 'completed'
        AND created_at >= ? AND created_at <= ?
      GROUP BY $groupBy
      ORDER BY label ASC
    ''',
      [dari, sampai],
    );
  }

  /// Data tren margin — per hari dalam periode
  Future<void> _loadTrendMargin() async {
    if (_activePeriod.isHarian) {
      _trendMarginData = [];
      return;
    }

    final db = await DatabaseHelperNew.instance.database;
    final dari = _activePeriod.dari
        .toIso8601String()
        .replaceAll('T', ' ')
        .substring(0, 19);
    final sampai = _activePeriod.sampai
        .toIso8601String()
        .replaceAll('T', ' ')
        .substring(0, 19);

    final raw = await db.rawQuery(
      '''
      SELECT 
        strftime('%Y-%m-%d', created_at) as tanggal,
        COALESCE(SUM(total_amount), 0) as omzet,
        COALESCE(SUM(gross_profit), 0) as laba_kotor,
        COALESCE(SUM(total_hpp), 0) as hpp
      FROM transactions
      WHERE status = 'completed'
        AND created_at >= ? AND created_at <= ?
      GROUP BY tanggal
      ORDER BY tanggal ASC
    ''',
      [dari, sampai],
    );

    // Hitung margin persen per hari
    _trendMarginData = raw.map((row) {
      double omzet = (row['omzet'] as num?)?.toDouble() ?? 0.0;
      double labaKotor = (row['laba_kotor'] as num?)?.toDouble() ?? 0.0;
      double margin = omzet > 0 ? (labaKotor / omzet) * 100 : 0.0;
      return {...row, 'margin_persen': margin};
    }).toList();
  }

  /// Top produk terlaris di periode aktif
  Future<void> _loadTopProduk() async {
    final db = await DatabaseHelperNew.instance.database;
    final dari = _activePeriod.dari
        .toIso8601String()
        .replaceAll('T', ' ')
        .substring(0, 19);
    final sampai = _activePeriod.sampai
        .toIso8601String()
        .replaceAll('T', ' ')
        .substring(0, 19);

    _topProdukList = await db.rawQuery(
      '''
      SELECT 
        ti.product_name,
        ti.product_type,
        SUM(ti.qty) as total_qty,
        SUM(ti.subtotal) as total_omzet,
        SUM(ti.total_hpp) as total_hpp
      FROM transaction_items ti
      JOIN transactions t ON t.id = ti.transaction_id
      WHERE t.status = 'completed'
        AND t.created_at >= ? AND t.created_at <= ?
      GROUP BY ti.product_name, ti.product_type
      ORDER BY total_omzet DESC
      LIMIT 10
    ''',
      [dari, sampai],
    );
  }

  /// Cek apakah periode bulanan ini sudah ditutup buku
  Future<void> _cekStatusTutupBuku() async {
    if (!_activePeriod.isBulanan) {
      _isPeriodClosed = false;
      _closingData = null;
      return;
    }

    final db = await DatabaseHelperNew.instance.database;
    final result = await db.query(
      'daily_closings',
      where: 'period_year = ? AND period_month = ?',
      whereArgs: [_activePeriod.dari.year, _activePeriod.dari.month],
    );

    _isPeriodClosed = result.isNotEmpty;
    _closingData = result.isNotEmpty ? Map.from(result.first) : null;
  }

  // =======================================================================
  // 5. TRANSAKSI — LOAD & FILTER
  // =======================================================================

  /// Load transaksi dengan pagination
  Future<void> _loadTransaksi({bool reset = false}) async {
    if (reset) {
      _txOffset = 0;
      _transaksiList = [];
    }

    _isTxLoading = true;
    notifyListeners();

    final db = await DatabaseHelperNew.instance.database;
    final dari = _activePeriod.dari
        .toIso8601String()
        .replaceAll('T', ' ')
        .substring(0, 19);
    final sampai = _activePeriod.sampai
        .toIso8601String()
        .replaceAll('T', ' ')
        .substring(0, 19);

    String whereClause = 'created_at >= ? AND created_at <= ?';
    List<dynamic> args = [dari, sampai];

    if (_transaksiFilter == 'Lunas') {
      whereClause += " AND status = 'completed'";
    } else if (_transaksiFilter == 'Void') {
      whereClause += " AND status = 'voided'";
    }

    if (_transaksiSearch.isNotEmpty) {
      whereClause += ' AND invoice_number LIKE ?';
      args.add('%$_transaksiSearch%');
    }

    final result = await db.query(
      'transactions',
      where: whereClause,
      whereArgs: args,
      orderBy: 'created_at DESC',
      limit: _txPageSize + 1,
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

  /// Load lebih banyak transaksi (pagination — "lihat semua")
  Future<void> loadMoreTransaksi() async {
    if (!_hasMoreTransaksi || _isTxLoading) return;
    await _loadTransaksi();
  }

  /// Ganti filter transaksi (Semua / Lunas / Void)
  Future<void> updateTransaksiFilter(String filter) async {
    _transaksiFilter = filter;
    await _loadTransaksi(reset: true);
  }

  /// Update search transaksi
  Future<void> updateTransaksiSearch(String keyword) async {
    _transaksiSearch = keyword;
    await _loadTransaksi(reset: true);
  }

  /// Load detail satu transaksi beserta item-itemnya
  Future<Map<String, dynamic>> loadDetailTransaksi(int transactionId) async {
    final db = await DatabaseHelperNew.instance.database;

    final tx = await db.query(
      'transactions',
      where: 'id = ?',
      whereArgs: [transactionId],
    );
    if (tx.isEmpty) return {};

    final items = await db.query(
      'transaction_items',
      where: 'transaction_id = ?',
      whereArgs: [transactionId],
      orderBy: 'id ASC',
    );

    return {'transaksi': tx.first, 'items': items};
  }

  // =======================================================================
  // 6. TUTUP BUKU
  // =======================================================================

  /// Cek kondisi sebelum tutup buku ditampilkan ke user
  /// Return map berisi status tiap checklist item
  Future<Map<String, dynamic>> preCekTutupBuku() async {
    final db = await DatabaseHelperNew.instance.database;
    final dari = _activePeriod.dari
        .toIso8601String()
        .replaceAll('T', ' ')
        .substring(0, 19);
    final sampai = _activePeriod.sampai
        .toIso8601String()
        .replaceAll('T', ' ')
        .substring(0, 19);

    // Cek apakah ada transaksi pending (tidak ada di skema kita, semua langsung completed)
    // Cek audit fisik terakhir di periode ini
    final auditData = await db.rawQuery(
      '''
      SELECT COUNT(*) as total 
      FROM audit_sessions 
      WHERE status = 'completed'
        AND started_at >= ? AND started_at <= ?
    ''',
      [dari, sampai],
    );

    bool sudahAudit = (auditData.first['total'] as num?)?.toInt() != 0;

    return {
      'tidak_ada_pending': true, // Selalu true di arsitektur kita
      'tidak_ada_void_pending': true, // Void langsung final
      'sudah_audit': sudahAudit,
    };
  }

  /// Eksekusi tutup buku — kunci semua transaksi periode ini
  Future<bool> eksekusiTutupBuku() async {
    if (!canTutupBuku) return false;

    _isLoading = true;
    notifyListeners();

    try {
      final db = await DatabaseHelperNew.instance.database;

      // Hitung snapshot stok akhir periode
      final stokSnapshot = await _buildStokSnapshot();

      // Kalkulasi ulang semua angka untuk memastikan akurasi
      final dari = _activePeriod.dari
          .toIso8601String()
          .replaceAll('T', ' ')
          .substring(0, 19);
      final sampai = _activePeriod.sampai
          .toIso8601String()
          .replaceAll('T', ' ')
          .substring(0, 19);

      final txData = await db.rawQuery(
        '''
        SELECT 
          COUNT(*) as total_transactions,
          COALESCE(SUM(total_amount), 0) as total_revenue,
          COALESCE(SUM(total_hpp), 0) as total_hpp,
          COALESCE(SUM(gross_profit), 0) as gross_profit
        FROM transactions
        WHERE status = 'completed'
          AND created_at >= ? AND created_at <= ?
      ''',
        [dari, sampai],
      );

      final lossData = await db.rawQuery(
        '''
        SELECT COALESCE(SUM(total_loss), 0) as total_loss
        FROM loss_logs
        WHERE created_at >= ? AND created_at <= ?
      ''',
        [dari, sampai],
      );

      double totalRevenue =
          (txData.first['total_revenue'] as num?)?.toDouble() ?? 0.0;
      double totalHpp = (txData.first['total_hpp'] as num?)?.toDouble() ?? 0.0;
      double grossProfit =
          (txData.first['gross_profit'] as num?)?.toDouble() ?? 0.0;
      double totalLoss =
          (lossData.first['total_loss'] as num?)?.toDouble() ?? 0.0;

      await db.insert('daily_closings', {
        'period_year': _activePeriod.dari.year,
        'period_month': _activePeriod.dari.month,
        'closed_at': DateTime.now().toIso8601String(),
        'total_transactions': txData.first['total_transactions'],
        'total_revenue': totalRevenue,
        'total_hpp': totalHpp,
        'gross_profit': grossProfit,
        'total_loss': totalLoss,
        'net_profit': grossProfit - totalLoss,
        'stock_snapshot_json': stokSnapshot,
        'summary_json': null, // Bisa diisi nanti untuk export
      });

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

  /// Build snapshot stok semua produk fisik aktif saat tutup buku
  Future<String> _buildStokSnapshot() async {
    final db = await DatabaseHelperNew.instance.database;
    final stokData = await db.rawQuery('''
      SELECT p.id, p.name, p.unit,
             COALESCE(SUM(sb.qty_remaining), 0) as stock_qty
      FROM products p
      LEFT JOIN stock_batches sb ON sb.product_id = p.id
      WHERE p.type = 'physical' AND p.is_active = 1
      GROUP BY p.id
    ''');

    // Simpan sebagai JSON string sederhana
    final buffer = StringBuffer('[');
    for (int i = 0; i < stokData.length; i++) {
      final item = stokData[i];
      buffer.write(
        '{"id":${item['id']},"name":"${item['name']}","unit":"${item['unit']}","qty":${item['stock_qty']}}',
      );
      if (i < stokData.length - 1) buffer.write(',');
    }
    buffer.write(']');
    return buffer.toString();
  }

  // =======================================================================
  // 7. AUDIT FISIK (dari halaman laporan)
  // =======================================================================

  /// Mulai sesi audit baru
  Future<void> mulaiAudit() async {
    _isLoading = true;
    notifyListeners();

    final db = await DatabaseHelperNew.instance.database;

    // Ambil semua produk fisik aktif beserta stok sistem saat ini
    final produkFisik = await db.rawQuery('''
      SELECT p.id, p.name, p.unit,
             COALESCE(SUM(sb.qty_remaining), 0) as stock_qty
      FROM products p
      LEFT JOIN stock_batches sb ON sb.product_id = p.id
      WHERE p.type = 'physical' AND p.is_active = 1
      GROUP BY p.id
      ORDER BY p.name ASC
    ''');

    int auditId = await db.insert('audit_sessions', {
      'started_at': DateTime.now().toIso8601String(),
      'status': 'in_progress',
      'total_products': produkFisik.length,
      'total_checked': 0,
      'total_skipped': 0,
      'total_discrepancy': 0,
      'total_loss_value': 0,
    });

    for (final produk in produkFisik) {
      await db.insert('audit_items', {
        'audit_id': auditId,
        'product_id': produk['id'],
        'qty_system': produk['stock_qty'],
        'status': 'pending',
        'resolved': 0,
      });
    }

    _activeAuditId = auditId;
    _activeAuditSession = {
      'id': auditId,
      'total_products': produkFisik.length,
      'status': 'in_progress',
    };

    await _loadAuditItems();
    _isLoading = false;
    notifyListeners();
  }

  /// Load semua audit items untuk sesi aktif
  Future<void> _loadAuditItems() async {
    if (_activeAuditId == null) return;
    final db = await DatabaseHelperNew.instance.database;

    _auditItems = await db.rawQuery(
      '''
      SELECT ai.*, p.name as product_name, p.unit
      FROM audit_items ai
      JOIN products p ON p.id = ai.product_id
      WHERE ai.audit_id = ?
      ORDER BY ai.id ASC
    ''',
      [_activeAuditId],
    );
  }

  /// Submit hasil cek satu produk
  Future<void> submitCekProduk({
    required int auditItemId,
    required int productId,
    required double qtySystem,
    required double qtyPhysical,
  }) async {
    final db = await DatabaseHelperNew.instance.database;
    double diff = qtyPhysical - qtySystem;
    bool adaSelisih = diff != 0;

    await db.transaction((txn) async {
      await txn.update(
        'audit_items',
        {
          'qty_physical': qtyPhysical,
          'qty_diff': diff,
          'status': 'checked',
          'resolved': adaSelisih ? 0 : 1,
        },
        where: 'id = ?',
        whereArgs: [auditItemId],
      );

      await txn.rawUpdate(
        '''
        UPDATE audit_sessions 
        SET total_checked = total_checked + 1,
            total_discrepancy = total_discrepancy + ?
        WHERE id = ?
      ''',
        [adaSelisih ? 1 : 0, _activeAuditId],
      );
    });

    await _loadAuditItems();
    notifyListeners();
  }

  /// Lewati satu produk dalam sesi audit
  Future<void> lewatiCekProduk(int auditItemId) async {
    final db = await DatabaseHelperNew.instance.database;
    await db.update(
      'audit_items',
      {'status': 'skipped', 'resolved': 1},
      where: 'id = ?',
      whereArgs: [auditItemId],
    );
    await db.rawUpdate(
      '''
      UPDATE audit_sessions 
      SET total_skipped = total_skipped + 1,
          total_checked = total_checked + 1
      WHERE id = ?
    ''',
      [_activeAuditId],
    );

    await _loadAuditItems();
    notifyListeners();
  }

  /// Tangani selisih — dipanggil dari halaman ringkasan selisih
  /// Ini hanya update status di audit_items; aksi nyata (catatKehilangan/koreksiBatch)
  /// dilakukan oleh ProdukController, lalu panggil markSelisihTertangani
  Future<void> markSelisihTertangani({
    required int auditItemId,
    required String
    penyebab, // 'expired','stolen','lost','correction','unknown'
  }) async {
    final db = await DatabaseHelperNew.instance.database;
    await db.update(
      'audit_items',
      {'discrepancy_cause': penyebab, 'resolved': 1},
      where: 'id = ?',
      whereArgs: [auditItemId],
    );
    await _loadAuditItems();
    notifyListeners();
  }

  /// Selesaikan sesi audit
  Future<void> selesaikanAudit() async {
    if (_activeAuditId == null) return;

    final db = await DatabaseHelperNew.instance.database;

    final lossData = await db.rawQuery(
      'SELECT COALESCE(SUM(total_loss), 0) as total FROM loss_logs WHERE audit_id = ?',
      [_activeAuditId],
    );
    double totalLoss = (lossData.first['total'] as num?)?.toDouble() ?? 0.0;

    await db.update(
      'audit_sessions',
      {
        'status': 'completed',
        'finished_at': DateTime.now().toIso8601String(),
        'total_loss_value': totalLoss,
      },
      where: 'id = ?',
      whereArgs: [_activeAuditId],
    );

    _activeAuditId = null;
    _activeAuditSession = null;
    _auditItems = [];

    await loadRiwayatAudit();
    notifyListeners();
  }

  /// Load riwayat semua sesi audit yang sudah selesai
  Future<void> loadRiwayatAudit() async {
    final db = await DatabaseHelperNew.instance.database;
    _riwayatAudit = await db.query(
      'audit_sessions',
      where: "status != 'in_progress'",
      orderBy: 'started_at DESC',
    );
    notifyListeners();
  }

  // =======================================================================
  // 8. FORMAT LAPORAN UNTUK WHATSAPP
  // =======================================================================

  /// Generate teks ringkasan laporan untuk dikirim ke WhatsApp
  /// Format monospace dengan backtick triple agar rapi di WhatsApp
  String generateWaRingkasan() {
    final period = _activePeriod.labelDisplay;
    final closedLabel = _isPeriodClosed ? ' _(SUDAH DITUTUP)_' : '';

    return '''*Laporan ${_isPeriodClosed ? 'Arsip ' : ''}$period*$closedLabel

```
Omzet       : ${_formatRupiah(totalOmzet)}
HPP         : ${_formatRupiah(totalHpp)}
Laba Kotor  : ${_formatRupiah(labaKotor)}
Bbn Rugi    : ${_formatRupiah(totalBebanKerugian)}
─────────────────────────
Laba Bersih : ${_formatRupiah(labaBersih)}
Margin      : ${marginPersen.toStringAsFixed(1)}%

Transaksi   : $jumlahTransaksi
Rata-rata   : ${_formatRupiah(rataRataTransaksi)}
```

_Dikirim dari Kasir Digital Padeharang_''';
  }

  /// Generate teks detail lengkap untuk dikirim ke WhatsApp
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
  // 9. HELPER PRIVATE
  // =======================================================================

  Future<double> _getOmzetPeriodeSebelumnya() async {
    final db = await DatabaseHelperNew.instance.database;
    DateTime dariPrev, sampaiPrev;

    if (_activePeriod.isBulanan) {
      final curr = _activePeriod.dari;
      int prevBulan = curr.month - 1;
      int prevTahun = curr.year;
      if (prevBulan < 1) {
        prevBulan = 12;
        prevTahun--;
      }
      dariPrev = DateTime(prevTahun, prevBulan, 1);
      sampaiPrev = DateTime(prevTahun, prevBulan + 1, 0, 23, 59, 59);
    } else if (_activePeriod.isHarian) {
      dariPrev = _activePeriod.dari.subtract(const Duration(days: 1));
      sampaiPrev = DateTime(
        dariPrev.year,
        dariPrev.month,
        dariPrev.day,
        23,
        59,
        59,
      );
    } else {
      return 0;
    }

    final result = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(total_amount), 0) as omzet
      FROM transactions
      WHERE status = 'completed'
        AND created_at >= ? AND created_at <= ?
    ''',
      [dariPrev.toIso8601String(), sampaiPrev.toIso8601String()],
    );

    return (result.first['omzet'] as num?)?.toDouble() ?? 0.0;
  }

  String _formatRupiah(double angka) {
    if (angka >= 1000000) {
      return 'Rp ${(angka / 1000000).toStringAsFixed(1)} jt';
    } else if (angka >= 1000) {
      return 'Rp ${(angka / 1000).toStringAsFixed(0)}rb';
    }
    return 'Rp ${angka.toStringAsFixed(0)}';
  }

  /// Build PeriodRange berdasarkan filter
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
