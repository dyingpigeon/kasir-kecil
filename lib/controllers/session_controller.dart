import 'package:flutter/material.dart';
import 'package:kasir_kecil/database/database_helper.dart';

// ═══════════════════════════════════════════════════════════════
// ENUM STATUS SESI
// ═══════════════════════════════════════════════════════════════

enum StatusSesi {
  /// Belum dicek ke DB (loading awal)
  loading,

  /// Tidak ada sesi sama sekali (fresh install / belum buka toko)
  belumAdaSesi,

  /// Sesi open dan aktif — kasir bisa transaksi
  aktif,

  /// Aplikasi dibuka tapi user pilih mode read-only
  readOnly,

  /// Sesi lama ditemukan tidak ditutup — tunggu keputusan user
  sesiTidakDitutup,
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
  int? _kasFisikInput;
  String? _catatanSelisih;
  String? _catatanHari;

  // ─── Getters ────────────────────────────────────────────────
  StatusSesi get status => _status;
  Map<String, dynamic>? get sesiAktif => _sesiAktif;
  Map<String, dynamic>? get sesiTidakDitutup => _sesiTidakDitutup;
  bool get isLoading => _isLoading;
  int get stepTutup => _stepTutup;

  bool get isKasirAktif => _status == StatusSesi.aktif;

  int get sesiAktifId => (_sesiAktif?['id'] as num?)?.toInt() ?? 0;

  int get modalAwalKas => (_sesiAktif?['modal_awal_kas'] as num?)?.toInt() ?? 0;

  // ─── Computed untuk tutup hari ──────────────────────────────
  int? _ekspektasiKas;
  Map<String, dynamic>? _snapshotSesi;

  int? get ekspektasiKas => _ekspektasiKas;
  int? get kasFisikInput => _kasFisikInput;
  Map<String, dynamic>? get snapshotSesi => _snapshotSesi;

  int get selisihKas {
    if (_kasFisikInput == null || _ekspektasiKas == null) return 0;
    return _kasFisikInput! - _ekspektasiKas!;
  }

  bool get adaSelisih => selisihKas != 0;

  // ═══════════════════════════════════════════════════════════════
  // 1. INISIALISASI — dipanggil saat app pertama buka
  // ═══════════════════════════════════════════════════════════════

  Future<void> inisialisasi() async {
    _status = StatusSesi.loading;
    debugPrint("inisialisasi dari controller");
    notifyListeners();

    try {
      final session = DatabaseHelperNew.instance.session;

      // Cek sesi aktif dulu
      final sesiAktif = await session.getSesiAktif();

      if (sesiAktif != null) {
        _sesiAktif = sesiAktif;
        _status = StatusSesi.aktif;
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

      // Hitung modal awal
      int modalAwal = 0;
      if (kasModel == 'auto') {
        modalAwal = await session.getKasAkhirSesiSebelumnya();
      }

      final sessionId = await session.bukaSesi(
        modalAwalKas: modalAwal,
        modalAwalSumber: kasModel,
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
  Future<void> bukaTokoManual(int modalAwal) async {
    _isLoading = true;
    notifyListeners();

    try {
      final session = DatabaseHelperNew.instance.session;

      final sessionId = await session.bukaSesi(
        modalAwalKas: modalAwal,
        modalAwalSumber: 'manual',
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
    _status = StatusSesi.aktif;
    notifyListeners();
  }

  // ═══════════════════════════════════════════════════════════════
  // 4. TUTUP HARI — STEPPER STATE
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

  void setKasFisikInput(int nominal) {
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
  // 5. EKSEKUSI TUTUP HARI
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

  /// Tutup sesi lama yang tidak ditutup.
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
      _status = StatusSesi.belumAdaSesi;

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
