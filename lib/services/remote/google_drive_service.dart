// lib/services/remote/google_drive_service.dart

import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:kasir_kecil/services/local/backup_service.dart'; // ← TAMBAH INI

class GoogleDriveService {
  static final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  static GoogleSignInAccount? currentUser;
  static bool _isInitialized = false;

  // 🔴 SAAT INI: driveFileScope untuk debugging
  // 🔜 PRODUKSI: Ganti ke driveAppdataScope agar file masuk folder tersembunyi
  static const List<String> _scopes = [drive.DriveApi.driveFileScope];
  // static const List<String> _scopes = [drive.DriveApi.driveAppdataScope];

  static Future<void> _ensureInitialized() async {
    if (!_isInitialized) {
      await _googleSignIn.initialize(
        serverClientId:
            '678311786935-nckabec4gul6fkmhr1728vgnkii86g26.apps.googleusercontent.com',
      );
      _isInitialized = true;
    }
  }

  static Future<GoogleSignInAccount?> loginGoogle() async {
    try {
      await _ensureInitialized();
      final account = await _googleSignIn.authenticate(scopeHint: _scopes);
      await account.authorizationClient.authorizeScopes(_scopes);
      currentUser = account;
      print("✅ Berhasil login sebagai: ${account.email}");
      return account;
    } catch (e) {
      print("❌ GAGAL LOGIN GOOGLE: $e");
      return null;
    }
  }

  static Future<void> logoutGoogle() async {
    try {
      await _ensureInitialized();
      await _googleSignIn.disconnect();
      currentUser = null;
      print("Log out berhasil.");
    } catch (e) {
      print("Error logout: $e");
    }
  }

  static Future<GoogleSignInAccount?> cekLoginSenyap() async {
    try {
      await _ensureInitialized();
      final account = await _googleSignIn.attemptLightweightAuthentication();
      if (account != null) {
        await account.authorizationClient.authorizeScopes(_scopes);
        currentUser = account;
        print("Sesi login senyap ditemukan: ${account.email}");
      }
      return account;
    } catch (e) {
      return null;
    }
  }

  // ─────────────────────────────────────────────────────────
  // UPLOAD TERENKRIPSI (fungsi utama yang dipakai production)
  // ─────────────────────────────────────────────────────────

  /// Upload database ke Google Drive dengan enkripsi AES-256.
  /// [googleUid] digunakan sebagai bahan kunci enkripsi.
  /// File yang diupload berekstensi .enc untuk membedakan dari backup mentah.
  static Future<bool> uploadBackupTerenkripsi(String googleUid) async {
    try {
      final account =
          currentUser ?? await _googleSignIn.attemptLightweightAuthentication();
      if (account == null) {
        print("❌ Gagal Cloud Backup: User belum login Google.");
        return false;
      }

      // Enkripsi database via BackupService
      final backupService = BackupService();
      final encryptedBytes = await backupService.ambilBytesDbTerenkripsi(
        googleUid,
      );
      if (encryptedBytes == null) {
        print("❌ Gagal enkripsi database untuk upload.");
        return false;
      }

      final Map<String, String>? authHeaders = await account.authorizationClient
          .authorizationHeaders(_scopes);
      if (authHeaders == null) {
        print("❌ Gagal mengambil header otorisasi.");
        return false;
      }

      final authenticateClient = AuthenticatedClient(authHeaders);
      final driveApi = drive.DriveApi(authenticateClient);

      // Tentukan parent — appDataFolder saat produksi, folder biasa saat debug
      final String folderId = await _getOrCreateFolder(
        driveApi,
        'kasir_kecil_backup',
      );

      final now = DateTime.now();
      final timestamp =
          "${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_"
          "${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}";

      final driveFile = drive.File()
        ..name =
            "kasir_kecil_cloud_backup_$timestamp.enc" // ← ekstensi .enc
        ..parents = [folderId];

      // Stream dari bytes terenkripsi
      final stream = Stream.fromIterable(
        _splitBytes(encryptedBytes, 65536), // chunk 64KB
      );
      final media = drive.Media(stream, encryptedBytes.length);

      await driveApi.files.create(driveFile, uploadMedia: media);
      print("✅ CLOUD BACKUP TERENKRIPSI SUKSES");
      return true;
    } catch (e) {
      print("❌ GAGAL UPLOAD TERENKRIPSI KE GDRIVE: $e");
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────
  // UPLOAD MENTAH (untuk debugging — hapus saat produksi)
  // ─────────────────────────────────────────────────────────

  static Future<bool> uploadBackupKeDrive(File dbFile) async {
    try {
      final account =
          currentUser ?? await _googleSignIn.attemptLightweightAuthentication();
      if (account == null) {
        print("❌ Gagal Cloud Backup: User belum login Google.");
        return false;
      }

      final Map<String, String>? authHeaders = await account.authorizationClient
          .authorizationHeaders(_scopes);
      if (authHeaders == null) {
        print("❌ Gagal mengambil header otorisasi.");
        return false;
      }

      final authenticateClient = AuthenticatedClient(authHeaders);
      final driveApi = drive.DriveApi(authenticateClient);

      final String folderId = await _getOrCreateFolder(
        driveApi,
        'kasir_kecil_backup',
      );

      final now = DateTime.now();
      final timestamp =
          "${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_"
          "${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}";

      final driveFile = drive.File()
        ..name = "kasir_kecil_cloud_backup_$timestamp.db"
        ..parents = [folderId];

      final media = drive.Media(dbFile.openRead(), dbFile.lengthSync());
      await driveApi.files.create(driveFile, uploadMedia: media);

      print("✅ CLOUD BACKUP SUKSES (mentah/debug)");
      return true;
    } catch (e) {
      print("❌ GAGAL UPLOAD KE GDRIVE: $e");
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────
  // PRIVATE HELPERS
  // ─────────────────────────────────────────────────────────

  static Future<String> _getOrCreateFolder(
    drive.DriveApi driveApi,
    String folderName,
  ) async {
    final result = await driveApi.files.list(
      q: "mimeType='application/vnd.google-apps.folder' and name='$folderName' and trashed=false",
      spaces: 'drive',
      $fields: 'files(id, name)',
    );

    if (result.files != null && result.files!.isNotEmpty) {
      return result.files!.first.id!;
    }

    final folder = drive.File()
      ..name = folderName
      ..mimeType = 'application/vnd.google-apps.folder';

    final created = await driveApi.files.create(folder);
    return created.id!;
  }

  /// Pecah Uint8List menjadi chunks untuk streaming upload
  static List<List<int>> _splitBytes(Uint8List bytes, int chunkSize) {
    final chunks = <List<int>>[];
    for (var i = 0; i < bytes.length; i += chunkSize) {
      chunks.add(
        bytes.sublist(
          i,
          i + chunkSize > bytes.length ? bytes.length : i + chunkSize,
        ),
      );
    }
    return chunks;
  }
}

/// HTTP Client yang membawa token auth Google secara otomatis
class AuthenticatedClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();

  AuthenticatedClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.addAll(_headers);
    return _client.send(request);
  }
}
