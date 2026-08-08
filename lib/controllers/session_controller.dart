// lib/controllers/session_controller.dart

import 'package:flutter/material.dart';
import 'package:kasir_kecil/database/database_helper.dart';

// ═══════════════════════════════════════════════════════════════
// ENUM STATUS SESI
// ═══════════════════════════════════════════════════════════════

enum StatusSesi {
  /// Belum dicek ke DB (loading awal)
  loading,

  /// Tidak ada sesi sama sekali (fresh install / pertama kali)
  belumAdaSesi,

  /// Sesi open dan aktif — kasir bisa transaksi
  aktif,

  /// Aplikasi dibuka tapi user pilih mode read-only
  readOnly,

  /// Sesi lama ditemukan tidak ditutup — tunggu keputusan user
  sesiTidakDitutup,

  /// Grace period aktif — sesi lama belum ditutup,
  /// tapi user sudah buka sesi baru
  gracePeriod,

  /// Grace period habis — kasir diblokir sampai tutup sesi lama
  gracePeriodHabis,
}

// ═══════════════════════════════════════════════════════════════
// SESSION CONTROLLER
// ═══════════════════════════════════════════════════════════════

class SessionController extends ChangeNotifier {
  // ─── State ──────────────────────────────────────────────────
  StatusSesi _status = StatusSesi.loading;
  Map<String, dynamic>? _sesiAktif;
  Map<String, dynamic>? _sesiTidakDitutup;
  bool _isLoading = false;

  // State tutup hari (stepper)
  int _stepTutup = 0;
  double? _kasFisikInput;
  String? _catatanSelisih;
  String? _catatanHari;

  // ─── Getters ────────────────────────────────────────────────
  StatusSesi get status => _status;
  Map<String, dynamic>? get sesiAktif => _sesiAktif;
  Map<String, dynamic>? get sesiTidakDitutup => _sesiTidakDitutup;
  bool get isLoading => _isLoading;
  int get stepTutup => _stepTutup;

  bool get isKasirAktif =>
      _status == StatusSesi.aktif || _status == StatusSesi.gracePeriod;

  bool get isGracePeriodAktif => _status == StatusSesi.gracePeriod;

  int get sesiAktifId => (_sesiAktif?['id'] as num?)?.toInt() ?? 0;

  int get graceCount => (_sesiAktif?['grace_trx_count'] as num?)?.toInt() ?? 0;

  int get graceLimit => (_sesiAktif?['grace_trx_limit'] as num?)?.toInt() ?? 3;

  int get graceSisa => (graceLimit - graceCount).clamp(0, graceLimit);

  double get modalAwalKas =>
      (_sesiAktif?['modal_awal_kas'] as num?)?.toDouble() ?? 0.0;

  // ─── Computed untuk tutup hari ──────────────────────────────
  double? _ekspektasiKas;
  Map<String, dynamic>? _snapshotSesi;

  double? get ekspektasiKas => _ekspektasiKas;
  double? get kasFisikInput => _kasFisikInput;
  Map<String, dynamic>? get snapshotSesi => _snapshotSesi;

  double get selisihKas {
    if (_kasFisikInput == null || _ekspektasiKas == null) return 0;
    return _kasFisikInput! - _ekspektasiKas!;
  }

  bool get adaSelisih => selisihKas != 0;

  // ═══════════════════════════════════════════════════════════════
  // 1. INISIALISASI — dipanggil saat app pertama buka
  // ═══════════════════════════════════════════════════════════════

  Future<void> inisialisasi() async {
    _status = StatusSesi.loading;
    notifyListeners();

    try {
      final session = DatabaseHelperNew.instance.session;

      // Cek sesi aktif dulu
      final sesiAktif = await session.getSesiAktif();

      if (sesiAktif != null) {
        _sesiAktif = sesiAktif;
        final isGrace = (sesiAktif['is_grace_period'] as num?)?.toInt() == 1;

        if (isGrace) {
          // Cek apakah grace period sudah habis
          final habis = await session.isGracePeriodHabis(
            (sesiAktif['id'] as num).toInt(),
          );
          _status = habis
              ? StatusSesi.gracePeriodHabis
              : StatusSesi.gracePeriod;
        } else {
          _status = StatusSesi.aktif;
        }
        notifyListeners();
        return;
      }

      // Tidak ada sesi aktif — cek apakah ada sesi yang tidak ditutup
      final sesiLama = await session.getSesiTidakDitutup();
      if (sesiLama != null) {
        _sesiTidakDitutup = sesiLama;
        _status = StatusSesi.sesiTidakDitutup;
        notifyListeners();
        return;
      }

      // Benar-benar tidak ada sesi — tampilkan prompt buka hari
      _status = StatusSesi.belumAdaSesi;
      notifyListeners();
    } catch (e) {
      debugPrint('SessionController.inisialisasi error: $e');
      _status = StatusSesi.belumAdaSesi;
      notifyListeners();
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // 2. BUKA HARI
  // ═══════════════════════════════════════════════════════════════

  /// Buka sesi normal.
  Future<void> bukaToko() async {
    _isLoading = true;
    notifyListeners();

    try {
      final session = DatabaseHelperNew.instance.session;
      final setting = DatabaseHelperNew.instance.setting;

      // Baca setting
      final kasModel = await setting.get('kas_model') ?? 'auto';
      final graceLimit =
          int.tryParse(await setting.get('grace_period_limit') ?? '3') ?? 3;

      // Hitung modal awal
      double modalAwal = 0;
      if (kasModel == 'auto') {
        modalAwal = await session.getKasAkhirSesiSebelumnya();
      }
      // Kalau 'manual', modal diisi 0 dulu — nanti ada dialog input di UI

      final sessionId = await session.bukaSesi(
        modalAwalKas: modalAwal,
        modalAwalSumber: kasModel,
        graceTrxLimit: graceLimit,
      );

      _sesiAktif = await session.getSesiById(sessionId);
      _status = StatusSesi.aktif;
    } catch (e) {
      debugPrint('SessionController.bukaToko error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Buka sesi dengan modal manual (untuk setting kas_model = 'manual').
  Future<void> bukaTokoManual(double modalAwal) async {
    _isLoading = true;
    notifyListeners();

    try {
      final session = DatabaseHelperNew.instance.session;
      final setting = DatabaseHelperNew.instance.setting;
      final graceLimit =
          int.tryParse(await setting.get('grace_period_limit') ?? '3') ?? 3;

      final sessionId = await session.bukaSesi(
        modalAwalKas: modalAwal,
        modalAwalSumber: 'manual',
        graceTrxLimit: graceLimit,
      );

      _sesiAktif = await session.getSesiById(sessionId);
      _status = StatusSesi.aktif;
    } catch (e) {
      debugPrint('SessionController.bukaTokoManual error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// User pilih mode read-only (tidak buka toko).
  void masukReadOnly() {
    _status = StatusSesi.readOnly;
    notifyListeners();
  }

  // ═══════════════════════════════════════════════════════════════
  // 3. PENANGANAN SESI TIDAK DITUTUP
  // ═══════════════════════════════════════════════════════════════

  /// User pilih "Lanjutkan sesi kemarin".
  Future<void> lanjutkanSesiLama() async {
    if (_sesiTidakDitutup == null) return;
    _sesiAktif = _sesiTidakDitutup;
    _sesiTidakDitutup = null;

    final isGrace = (_sesiAktif!['is_grace_period'] as num?)?.toInt() == 1;
    if (isGrace) {
      final habis = await DatabaseHelperNew.instance.session.isGracePeriodHabis(
        sesiAktifId,
      );
      _status = habis ? StatusSesi.gracePeriodHabis : StatusSesi.gracePeriod;
    } else {
      _status = StatusSesi.aktif;
    }
    notifyListeners();
  }

  /// User pilih "Buka hari baru" — sesi lama di-grace-period,
  /// buka sesi baru dengan flag grace.
  Future<void> bukaHariBaruDenganGrace() async {
    if (_sesiTidakDitutup == null) return;
    _isLoading = true;
    notifyListeners();

    try {
      final session = DatabaseHelperNew.instance.session;
      final setting = DatabaseHelperNew.instance.setting;
      final graceLimit =
          int.tryParse(await setting.get('grace_period_limit') ?? '3') ?? 3;

      // Sesi lama tetap 'open' — akan diselesaikan user nanti lewat flow tutup hari
      // Buka sesi baru dengan flag grace period
      final kasModel = await setting.get('kas_model') ?? 'auto';
      double modalAwal = 0;
      if (kasModel == 'auto') {
        modalAwal = await session.getKasAkhirSesiSebelumnya();
      }

      final sessionId = await session.bukaSesi(
        modalAwalKas: modalAwal,
        modalAwalSumber: kasModel,
        graceTrxLimit: graceLimit,
        isGracePeriod: true,
      );

      _sesiAktif = await session.getSesiById(sessionId);
      _sesiTidakDitutup = _sesiTidakDitutup; // tetap simpan untuk tutup nanti
      _status = StatusSesi.gracePeriod;
    } catch (e) {
      debugPrint('SessionController.bukaHariBaruDenganGrace error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // 4. GRACE PERIOD — dipanggil dari KasirController setiap transaksi
  // ═══════════════════════════════════════════════════════════════

  /// Tambah hitungan grace period. Dipanggil setelah transaksi berhasil.
  Future<void> tambahGraceTrx() async {
    if (!isGracePeriodAktif) return;

    await DatabaseHelperNew.instance.session.tambahGraceTrxCount(sesiAktifId);

    // Refresh sesi aktif
    _sesiAktif = await DatabaseHelperNew.instance.session.getSesiById(
      sesiAktifId,
    );

    final habis = await DatabaseHelperNew.instance.session.isGracePeriodHabis(
      sesiAktifId,
    );
    if (habis) {
      _status = StatusSesi.gracePeriodHabis;
    }
    notifyListeners();
  }

  // ═══════════════════════════════════════════════════════════════
  // 5. TUTUP HARI — STEPPER STATE
  // ═══════════════════════════════════════════════════════════════

  /// Mulai flow tutup hari — load data yang dibutuhkan.
  Future<void> mulaiTutupHari() async {
    if (_sesiAktif == null) return;
    _isLoading = true;
    _stepTutup = 0;
    _kasFisikInput = null;
    _catatanSelisih = null;
    _catatanHari = null;
    notifyListeners();

    try {
      final session = DatabaseHelperNew.instance.session;

      // Hitung ekspektasi kas
      _ekspektasiKas = await session.hitungEkspektasiKas(
        sessionId: sesiAktifId,
        modalAwal: modalAwalKas,
      );

      // Ambil snapshot finansial
      _snapshotSesi = await session.getSnapshotSesi(sesiAktifId);
    } catch (e) {
      debugPrint('SessionController.mulaiTutupHari error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Step 1: Cek Kas ──────────────────────────────────────────

  void setKasFisikInput(double nominal) {
    _kasFisikInput = nominal;
    notifyListeners();
  }

  void setCatatanSelisih(String catatan) {
    _catatanSelisih = catatan;
    notifyListeners();
  }

  /// Validasi step 1 — kalau ada selisih, catatan wajib diisi.
  bool isStep1Valid() {
    if (_kasFisikInput == null) return false;
    if (adaSelisih &&
        (_catatanSelisih == null || _catatanSelisih!.trim().isEmpty)) {
      return false;
    }
    return true;
  }

  // ── Step 2: Ringkasan (read-only, tidak ada input) ───────────

  // ── Step 3: Catatan Hari (opsional) ─────────────────────────

  void setCatatanHari(String catatan) {
    _catatanHari = catatan;
    notifyListeners();
  }

  // ── Navigasi step ────────────────────────────────────────────

  void nextStep() {
    _stepTutup++;
    notifyListeners();
  }

  void prevStep() {
    if (_stepTutup > 0) _stepTutup--;
    notifyListeners();
  }

  // ═══════════════════════════════════════════════════════════════
  // 6. EKSEKUSI TUTUP HARI
  // ═══════════════════════════════════════════════════════════════

  /// Eksekusi tutup hari — dipanggil di step 4 (konfirmasi).
  /// Return true jika berhasil.
  Future<bool> eksekusiTutupHari() async {
    if (_sesiAktif == null ||
        _kasFisikInput == null ||
        _ekspektasiKas == null ||
        _snapshotSesi == null) {
      return false;
    }

    _isLoading = true;
    notifyListeners();

    try {
      await DatabaseHelperNew.instance.session.tutupSesi(
        sessionId: sesiAktifId,
        kasFisikAkhir: _kasFisikInput!,
        ekspektasiKas: _ekspektasiKas!,
        selisihKas: selisihKas,
        catatanSelisih: _catatanSelisih,
        catatanHari: _catatanHari,
        snapshot: _snapshotSesi!,
      );

      // Reset state sesi
      _sesiAktif = null;
      _status = StatusSesi.belumAdaSesi;
      _stepTutup = 0;
      _kasFisikInput = null;
      _ekspektasiKas = null;
      _snapshotSesi = null;
      _catatanSelisih = null;
      _catatanHari = null;

      return true;
    } catch (e) {
      debugPrint('SessionController.eksekusiTutupHari error: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Tutup sesi lama yang tidak ditutup (dari grace period flow).
  Future<bool> eksekusiTutupSesiLama() async {
    if (_sesiTidakDitutup == null) return false;

    _isLoading = true;
    notifyListeners();

    try {
      final sesiLamaId = (_sesiTidakDitutup!['id'] as num).toInt();

      if (_kasFisikInput != null && _ekspektasiKas != null) {
        // User mengisi cek kas untuk sesi lama
        final snapshot = await DatabaseHelperNew.instance.session
            .getSnapshotSesi(sesiLamaId);

        await DatabaseHelperNew.instance.session.tutupSesi(
          sessionId: sesiLamaId,
          kasFisikAkhir: _kasFisikInput!,
          ekspektasiKas: _ekspektasiKas!,
          selisihKas: selisihKas,
          catatanSelisih: _catatanSelisih,
          catatanHari: _catatanHari,
          snapshot: snapshot,
        );
      } else {
        // Force close tanpa cek kas
        await DatabaseHelperNew.instance.session.forceCloseSesi(sesiLamaId);
      }

      _sesiTidakDitutup = null;

      // Setelah sesi lama ditutup, kalau sesi aktif sekarang grace period
      // → ubah status jadi aktif normal
      if (_sesiAktif != null) {
        _status = StatusSesi.aktif;
      } else {
        _status = StatusSesi.belumAdaSesi;
      }

      return true;
    } catch (e) {
      debugPrint('SessionController.eksekusiTutupSesiLama error: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
