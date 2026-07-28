import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;

class GoogleDriveService {
  static final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  static GoogleSignInAccount? currentUser;
  static bool _isInitialized = false;

  // 🔴 UBAH SCOPE: Menggunakan driveAppdataScope agar file masuk ke folder tersembunyi (appDataFolder)
  // static const List<String> _scopes = [drive.DriveApi.driveAppdataScope];

  // Ubah scope dari driveAppdataScope ke driveFileScope
  static const List<String> _scopes = [drive.DriveApi.driveFileScope];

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

  // /// 🔴 FUNGSI UPLOAD: Menembak file database langsung ke Hidden Folder AppData Google Drive
  // /// FUNGSI UPLOAD: Menembak file database langsung ke Hidden Folder AppData Google Drive
  // /// FUNGSI UPLOAD: Menembak file database langsung ke Hidden Folder AppData Google Drive
  // static Future<bool> uploadBackupKeDrive(File dbFile) async {
  //   try {
  //     // Pastikan user sudah login
  //     final account =
  //         currentUser ?? await _googleSignIn.attemptLightweightAuthentication();
  //     if (account == null) {
  //       print("❌ Gagal Cloud Backup: User belum login Google.");
  //       return false;
  //     }

  //     print("Mengambil token otorisasi aktif...");

  //     // 🔴 PERBAIKAN MATANG: Panggil dengan nama fungsi yang benar sesuai kelasmu
  //     final Map<String, String>? authHeaders = await account.authorizationClient
  //         .authorizationHeaders(_scopes);

  //     if (authHeaders == null) {
  //       print("❌ Gagal mengambil header otorisasi. Token kosong.");
  //       return false;
  //     }

  //     final authenticateClient = AuthenticatedClient(authHeaders);
  //     final driveApi = drive.DriveApi(authenticateClient);

  //     // Metadata file Google Drive
  //     final now = DateTime.now();
  //     final timestamp =
  //         "${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}";

  //     final driveFile = drive.File()
  //       ..name = "kasir_kecil_cloud_backup_$timestamp.db"
  //       ..parents = ['appDataFolder'];

  //     print("Sedang mengunggah file ke Google Drive AppData...");
  //     final media = drive.Media(dbFile.openRead(), dbFile.lengthSync());

  //     await driveApi.files.create(driveFile, uploadMedia: media);
  //     print(
  //       "✅ CLOUD BACKUP SUKSES: Tersimpan aman di Hidden AppData Google Drive.",
  //     );
  //     return true;
  //   } catch (e) {
  //     print("❌ GAGAL UPLOAD KE GDRIVE: $e");
  //     return false;
  //   }
  // }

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
        print("❌ Gagal mengambil header otorisasi. Token kosong.");
        return false;
      }

      final authenticateClient = AuthenticatedClient(authHeaders);
      final driveApi = drive.DriveApi(authenticateClient);

      // Cari folder "kasir_kecil_backup", buat kalau belum ada
      final String folderId = await _getOrCreateFolder(
        driveApi,
        'kasir_kecil_backup',
      );

      // Upload file ke folder tersebut
      final now = DateTime.now();
      final timestamp =
          "${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}";

      final driveFile = drive.File()
        ..name = "kasir_kecil_cloud_backup_$timestamp.db"
        ..parents = [folderId]; // ← pakai folderId, bukan 'appDataFolder'

      final media = drive.Media(dbFile.openRead(), dbFile.lengthSync());
      await driveApi.files.create(driveFile, uploadMedia: media);

      print("✅ CLOUD BACKUP SUKSES: Tersimpan di Drive/kasir_kecil_backup/");
      return true;
    } catch (e) {
      print("❌ GAGAL UPLOAD KE GDRIVE: $e");
      return false;
    }
  }

  /// Cari folder by name, return ID-nya. Buat baru kalau belum ada.
  static Future<String> _getOrCreateFolder(
    drive.DriveApi driveApi,
    String folderName,
  ) async {
    // Cari dulu
    final result = await driveApi.files.list(
      q: "mimeType='application/vnd.google-apps.folder' and name='$folderName' and trashed=false",
      spaces: 'drive',
      $fields: 'files(id, name)',
    );

    if (result.files != null && result.files!.isNotEmpty) {
      print("📁 Folder '$folderName' ditemukan: ${result.files!.first.id}");
      return result.files!.first.id!;
    }

    // Belum ada → buat baru
    final folder = drive.File()
      ..name = folderName
      ..mimeType = 'application/vnd.google-apps.folder';

    final created = await driveApi.files.create(folder);
    print("📁 Folder '$folderName' dibuat baru: ${created.id}");
    return created.id!;
  }
}

/// 🔴 HTTP CLIENT HELPER: Pembungkus HTTP request agar membawa token auth Google secara otomatis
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
