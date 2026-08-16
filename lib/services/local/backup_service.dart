// // lib/services/local/backup_service.dart

// import 'dart:io';
// import 'dart:typed_data';
// import 'package:flutter/material.dart';
// import 'package:path/path.dart';
// import 'package:path_provider/path_provider.dart';
// import 'package:permission_handler/permission_handler.dart';
// import 'package:sqflite/sqflite.dart';

// import 'package:kasir_kecil/database/database_helper.dart';
// import 'package:kasir_kecil/database/core/database_core.dart';
// import 'package:kasir_kecil/database/core/database_constants.dart';
// import 'package:kasir_kecil/utils/backup_encryption_helper.dart';
// import 'package:kasir_kecil/services/local/pin_service.dart';

// // Pastikan import ini ada di bagian atas file
// import 'package:kasir_kecil/database/tables/table_payment_methods.dart';
// import 'package:kasir_kecil/database/seeds/seed_payment_methods.dart';

// class BackupService {
//   // Menggunakan nama DB dari DatabaseConstants
//   static final String _databaseName = DatabaseConstants.databaseName;
//   static const String _backupFileName = "kasir_kecil_backup.db";

//   final _dbHelper = DatabaseHelperNew.instance;

//   // ─────────────────────────────────────────────────────────
//   // HELPER FILE
//   // ─────────────────────────────────────────────────────────

//   /// Mengambil File instance dari database utama yang sedang aktif
//   Future<File?> getActiveDatabaseFile() async {
//     try {
//       final dbPath = await getDatabasesPath();
//       final file = File(join(dbPath, _databaseName));
//       return await file.exists() ? file : null;
//     } catch (e) {
//       debugPrint("Error getActiveDatabaseFile: $e");
//       return null;
//     }
//   }

//   // ─────────────────────────────────────────────────────────
//   // BACKUP LOKAL (tidak terenkripsi — untuk pemulihan cepat)
//   // ─────────────────────────────────────────────────────────

//   Future<bool> backupLokal({String trigger = 'manual'}) async {
//     try {
//       final sourceFile = await getActiveDatabaseFile();

//       if (sourceFile == null) {
//         await _dbHelper.backup.saveLog(
//           type: 'local',
//           trigger: trigger,
//           status: 'failed',
//           errorMsg: 'File database tidak ditemukan',
//         );
//         return false;
//       }

//       // Lokasi A: internal app — selalu jalan, tidak perlu izin
//       final docDir = await getApplicationDocumentsDirectory();
//       final internalBackupFile = File(join(docDir.path, _backupFileName));
//       await sourceFile.copy(internalBackupFile.path);

//       // Lokasi B: Downloads publik — hanya saat manual (user yang memicu)
//       bool lokalBSukses = false;
//       if (trigger == 'manual' && Platform.isAndroid) {
//         var status = await Permission.manageExternalStorage.status;
//         if (!status.isGranted) {
//           status = await Permission.manageExternalStorage.request();
//         }

//         if (status.isGranted) {
//           final targetDir = Directory(
//             '/storage/emulated/0/Download/Kasir Kecil',
//           );
//           if (!await targetDir.exists()) {
//             await targetDir.create(recursive: true);
//           }

//           final now = DateTime.now();
//           final timestamp =
//               "${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_"
//               "${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}";

//           final publicFile = File(
//             join(targetDir.path, "kasir_kecil_backup_$timestamp.kkcl"),
//           );
//           await sourceFile.copy(publicFile.path);
//           lokalBSukses = true;
//         }
//       }

//       await _dbHelper.backup.saveLog(
//         type: 'local',
//         trigger: trigger,
//         status: trigger == 'manual'
//             ? (lokalBSukses ? 'success' : 'partial')
//             : 'success',
//         fileRef: internalBackupFile.path,
//         fileSize: await internalBackupFile.length(),
//         errorMsg: (trigger == 'manual' && !lokalBSukses)
//             ? 'Izin storage publik ditolak (lokasi A tetap tersimpan)'
//             : null,
//       );

//       return true;
//     } catch (e) {
//       await _dbHelper.backup.saveLog(
//         type: 'local',
//         trigger: trigger,
//         status: 'failed',
//         errorMsg: e.toString(),
//       );
//       return false;
//     }
//   }

//   // ─────────────────────────────────────────────────────────
//   // AMBIL BYTES DATABASE TERENKRIPSI (untuk dikirim ke cloud)
//   // ─────────────────────────────────────────────────────────

//   /// Membaca file database aktif, mengenkripsinya dengan AES-256,
//   /// dan mengembalikan bytes siap upload.
//   Future<Uint8List?> ambilBytesDbTerenkripsi(String googleUid) async {
//     try {
//       final sourceFile = await getActiveDatabaseFile();

//       if (sourceFile == null) {
//         return null;
//       }

//       final plainBytes = await sourceFile.readAsBytes();
//       final encryptedBytes = await BackupEncryptionHelper.enkripsi(
//         plainBytes,
//         googleUid,
//       );

//       return encryptedBytes;
//     } catch (e) {
//       debugPrint('❌ Gagal enkripsi database: $e');
//       return null;
//     }
//   }

//   // ─────────────────────────────────────────────────────────
//   // RESTORE DARI BYTES TERENKRIPSI (dari cloud)
//   // ─────────────────────────────────────────────────────────

//   /// Mendekripsi [encryptedBytes] lalu menimpa database aktif secara aman.
//   // Future<bool> restoreDariBytesCloud(
//   //   Uint8List encryptedBytes,
//   //   String googleUid,
//   // ) async {
//   //   try {
//   //     final plainBytes = await BackupEncryptionHelper.dekripsi(
//   //       encryptedBytes,
//   //       googleUid,
//   //     );

//   //     final dbPath = await getDatabasesPath();
//   //     final targetPath = join(dbPath, _databaseName);
//   //     final targetFile = File(targetPath);

//   //     // 1. Tutup koneksi aktif lewat DatabaseCore
//   //     await DatabaseCore.instance.closeDatabase();

//   //     // 2. Tulis bytes hasil dekripsi ke file database
//   //     await targetFile.writeAsBytes(plainBytes, flush: true);

//   //     // 3. Re-open koneksi baru
//   //     await DatabaseCore.instance.reinitDatabase();

//   //     return true;
//   //   } catch (e) {
//   //     debugPrint('❌ Gagal restore dari cloud: $e');
//   //     await DatabaseCore.instance.reinitDatabase();
//   //     return false;
//   //   }
//   // }

//   // ─────────────────────────────────────────────────────────
//   // RESTORE LOKAL (tidak terenkripsi — fallback cepat)
//   // ─────────────────────────────────────────────────────────

//   // Future<bool> restoreLokal() async {
//   //   try {
//   //     final docDir = await getApplicationDocumentsDirectory();
//   //     final internalBackupFile = File(join(docDir.path, _backupFileName));

//   //     if (await internalBackupFile.exists()) {
//   //       return await _executeOverwrite(internalBackupFile);
//   //     }

//   //     final publicFallback = File(
//   //       '/storage/emulated/0/Download/Kasir Kecil/$_backupFileName',
//   //     );
//   //     if (await publicFallback.exists()) {
//   //       return await _executeOverwrite(publicFallback);
//   //     }

//   //     return false;
//   //   } catch (e) {
//   //     debugPrint("Error restoreLokal: $e");
//   //     return false;
//   //   }
//   // }

//   // Future<bool> restoreLokal() async {
//   //   try {
//   //     final docDir = await getApplicationDocumentsDirectory();
//   //     final internalBackupFile = File(join(docDir.path, _backupFileName));
//   //     final dbPath = await getDatabasesPath();
//   //     final targetFile = join(dbPath, _databaseName);

//   //     bool restored = false;

//   //     if (await internalBackupFile.exists()) {
//   //       await internalBackupFile.copy(targetFile);
//   //       restored = true;
//   //     } else {
//   //       final publicFallback = File(
//   //         '/storage/emulated/0/Download/$_backupFileName',
//   //       );
//   //       if (await publicFallback.exists()) {
//   //         await publicFallback.copy(targetFile);
//   //         restored = true;
//   //       }
//   //     }

//   //     if (restored) {
//   //       // Reset semua setting keamanan agar tidak konflik
//   //       // PIN ada di SecureStorage/SharedPrefs, tidak ikut backup DB
//   //       await _resetSecuritySettings();
//   //     }

//   //     return restored;
//   //   } catch (e) {
//   //     return false;
//   //   }
//   // }

//   Future<void> _resetSecuritySettings() async {
//     try {
//       // Reset di DB
//       final db = await DatabaseHelperNew.instance.security;
//       await db.setAppLockEnabled(false);
//       await db.setBiometricEnabled(false);

//       // Hapus PIN dari SecureStorage dan SharedPreferences
//       final pinService = PinService();
//       await pinService.deletePin();

//       print("✅ Security settings berhasil di-reset setelah restore.");
//     } catch (e) {
//       print("⚠️ Gagal reset security settings: $e");
//     }
//   }

//   // ─────────────────────────────────────────────────────────
//   // RESTORE DARI FILE KUSTOM (FilePicker)
//   // ─────────────────────────────────────────────────────────

//   Future<bool> restoreFromFile(String filePath) async {
//     try {
//       final sourceFile = File(filePath);
//       if (!await sourceFile.exists()) return false;

//       return await _executeOverwrite(sourceFile);
//     } catch (e) {
//       debugPrint("Error restoreFromFile: $e");
//       return false;
//     }
//   }

//   // ─────────────────────────────────────────────────────────
//   // HELPER OVERWRITE AMAN FOR LOKAL / FILE RESTORE
//   // ─────────────────────────────────────────────────────────

//   // Future<bool> _executeOverwrite(File sourceFile) async {
//   //   try {
//   //     final dbPath = await getDatabasesPath();
//   //     final targetPath = join(dbPath, _databaseName);

//   //     // 1. Tutup koneksi aktif agar tidak deadlock
//   //     await DatabaseCore.instance.closeDatabase();

//   //     // 2. Timpa file database
//   //     await sourceFile.copy(targetPath);

//   //     // 3. Buka kembali koneksi baru
//   //     await DatabaseCore.instance.reinitDatabase();

//   //     return true;
//   //   } catch (e) {
//   //     debugPrint("Gagal overwrite database: $e");
//   //     await DatabaseCore.instance.reinitDatabase();
//   //     return false;
//   //   }
//   // }

//   // ─────────────────────────────────────────────────────────
//   // RESTORE DARI BYTES TERENKRIPSI (dari cloud)
//   // ─────────────────────────────────────────────────────────

//   Future<bool> restoreDariBytesCloud(
//     Uint8List encryptedBytes,
//     String googleUid,
//   ) async {
//     try {
//       final plainBytes = await BackupEncryptionHelper.dekripsi(
//         encryptedBytes,
//         googleUid,
//       );

//       final dbPath = await getDatabasesPath();
//       final targetPath = join(dbPath, _databaseName);
//       final targetFile = File(targetPath);

//       // 1. Tutup koneksi aktif lewat DatabaseCore
//       await DatabaseCore.instance.closeDatabase();

//       // 2. Tulis bytes hasil dekripsi ke file database
//       await targetFile.writeAsBytes(plainBytes, flush: true);

//       // 3. Re-open koneksi baru
//       await DatabaseCore.instance.reinitDatabase();

//       // 4. RESET SECURITY (PENTING!)
//       await _resetSecuritySettings();

//       return true;
//     } catch (e) {
//       debugPrint('❌ Gagal restore dari cloud: $e');
//       await DatabaseCore.instance.reinitDatabase();
//       return false;
//     }
//   }

//   // ─────────────────────────────────────────────────────────
//   // RESTORE LOKAL (tidak terenkripsi)
//   // ─────────────────────────────────────────────────────────

//   Future<bool> restoreLokal() async {
//     try {
//       final docDir = await getApplicationDocumentsDirectory();
//       final internalBackupFile = File(join(docDir.path, _backupFileName));

//       if (await internalBackupFile.exists()) {
//         return await _executeOverwrite(internalBackupFile);
//       }

//       final publicFallback = File(
//         '/storage/emulated/0/Download/Kasir Kecil/$_backupFileName',
//       );
//       if (await publicFallback.exists()) {
//         return await _executeOverwrite(publicFallback);
//       }

//       return false;
//     } catch (e) {
//       debugPrint("Error restoreLokal: $e");
//       return false;
//     }
//   }

//   // ─────────────────────────────────────────────────────────
//   // HELPER OVERWRITE AMAN UTAMA
//   // ─────────────────────────────────────────────────────────

//   // Future<void> _ensureSchemaUpToDate() async {
//   //   try {
//   //     final db = await DatabaseCore.instance.database;

//   //     // 1. KAMUS SKEMA Wajib (Bisa ditambah terus di masa depan)
//   //     // Format: { 'nama_tabel' : { 'nama_kolom' : 'QUERY_ALTER_TABLE' } }
//   //     final Map<String, Map<String, String>> requiredSchema = {
//   //       'transactions': {
//   //         'payment_method_id':
//   //             "ALTER TABLE transactions ADD COLUMN payment_method_id TEXT NOT NULL DEFAULT 'cash'",
//   //         // Contoh untuk update berikutnya:
//   //         // 'discount_amount': "ALTER TABLE transactions ADD COLUMN discount_amount INTEGER DEFAULT 0",
//   //       },
//   //       // Contoh tabel lain di masa depan:
//   //       // 'products': {
//   //       //   'is_favorite': "ALTER TABLE products ADD COLUMN is_favorite INTEGER DEFAULT 0",
//   //       // }
//   //     };

//   //     // 2. LOOPING PENGECEKAN
//   //     for (String tableName in requiredSchema.keys) {
//   //       // Ambil struktur kolom dari tabel yang sedang dicek
//   //       final List<Map<String, dynamic>> columns = await db.rawQuery(
//   //         "PRAGMA table_info($tableName)",
//   //       );
//   //       final existingColumnNames = columns
//   //           .map((c) => c['name'] as String)
//   //           .toList();

//   //       final columnsToCheck = requiredSchema[tableName]!;

//   //       for (String requiredColName in columnsToCheck.keys) {
//   //         // Jika kolom tidak ditemukan di database saat ini...
//   //         if (!existingColumnNames.contains(requiredColName)) {
//   //           final alterQuery = columnsToCheck[requiredColName]!;

//   //           // ...Eksekusi penambahan kolom
//   //           await db.execute(alterQuery);
//   //           debugPrint(
//   //             "✅ Schema Auto-Patch: Kolom '$requiredColName' ditambahkan ke tabel '$tableName'.",
//   //           );
//   //         }
//   //       }
//   //     }

//   //     // 3. Pastikan Index juga terbuat (aman dieksekusi berulang karena IF NOT EXISTS)
//   //     await db.execute(
//   //       "CREATE INDEX IF NOT EXISTS idx_transactions_payment ON transactions (payment_method_id)",
//   //     );
//   //   } catch (e) {
//   //     debugPrint("⚠️ Gagal menjalankan Schema Validator: $e");
//   //   }
//   // }

//   Future<void> _ensureSchemaUpToDate() async {
//     try {
//       final db = await DatabaseCore.instance.database;

//       // =========================================================
//       // 1. CEK TABEL YANG HILANG (MISSING TABLES)
//       // =========================================================

//       // Cek apakah tabel payment_methods ada di file DB ini
//       final tableCheck = await db.rawQuery(
//         "SELECT name FROM sqlite_master WHERE type='table' AND name='payment_methods'",
//       );

//       if (tableCheck.isEmpty) {
//         // Jika tabel tidak ada, ciptakan dan langsung jalankan Seeder-nya
//         await PaymentMethods.create(db);
//         await SeedPaymentMethods.run(db);
//         debugPrint(
//           "✅ Schema Auto-Patch: Tabel 'payment_methods' diciptakan & di-seed.",
//         );
//       }

//       // =========================================================
//       // 2. CEK KOLOM YANG HILANG (MISSING COLUMNS)
//       // =========================================================

//       final Map<String, Map<String, String>> requiredSchema = {
//         'transactions': {
//           'payment_method_id':
//               "ALTER TABLE transactions ADD COLUMN payment_method_id TEXT NOT NULL DEFAULT 'cash'",
//         },
//       };

//       for (String tableName in requiredSchema.keys) {
//         // Ambil struktur kolom dari tabel
//         final List<Map<String, dynamic>> columns = await db.rawQuery(
//           "PRAGMA table_info($tableName)",
//         );
//         final existingColumnNames = columns
//             .map((c) => c['name'] as String)
//             .toList();

//         final columnsToCheck = requiredSchema[tableName]!;

//         for (String requiredColName in columnsToCheck.keys) {
//           if (!existingColumnNames.contains(requiredColName)) {
//             final alterQuery = columnsToCheck[requiredColName]!;
//             await db.execute(alterQuery);
//             debugPrint(
//               "✅ Schema Auto-Patch: Kolom '$requiredColName' ditambahkan ke tabel '$tableName'.",
//             );
//           }
//         }
//       }

//       // 3. Pastikan Index terbuat
//       await db.execute(
//         "CREATE INDEX IF NOT EXISTS idx_transactions_payment ON transactions (payment_method_id)",
//       );
//     } catch (e) {
//       debugPrint("⚠️ Gagal menjalankan Schema Validator: $e");
//     }
//   }

//   Future<bool> _executeOverwrite(File sourceFile) async {
//     try {
//       final dbPath = await getDatabasesPath();
//       final targetPath = join(dbPath, _databaseName);

//       // 1. Tutup koneksi aktif agar file tidak ter-lock oleh SQLite
//       await DatabaseCore.instance.closeDatabase();

//       // 2. Timpa file database
//       await sourceFile.copy(targetPath);

//       // 3. Buka kembali koneksi baru
//       await DatabaseCore.instance.reinitDatabase();

//       // 4. Paksa reset security settings di DB baru dan hapus PIN lama
//       await _resetSecuritySettings();
//       await _ensureSchemaUpToDate(); // ← TAMBAHKAN DI SINI

//       return true;
//     } catch (e) {
//       debugPrint("Gagal overwrite database: $e");
//       await DatabaseCore.instance.reinitDatabase();
//       return false;
//     }
//   }
// }

// lib/services/local/backup_service.dart

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sqflite/sqflite.dart';

import 'package:kasir_kecil/database/database_helper.dart';
import 'package:kasir_kecil/database/core/database_core.dart';
import 'package:kasir_kecil/database/core/database_constants.dart';
import 'package:kasir_kecil/utils/backup_encryption_helper.dart';
import 'package:kasir_kecil/services/local/pin_service.dart';

// Import modul ZIP yang baru dibuat
import 'package:kasir_kecil/utils/backup_zip_util.dart';

// Pastikan import ini ada di bagian atas file
import 'package:kasir_kecil/database/tables/table_payment_methods.dart';
import 'package:kasir_kecil/database/tables/table_correction_logs.dart';
import 'package:kasir_kecil/database/tables/table_transaction_correction_logs.dart';
import 'package:kasir_kecil/database/tables/table_daily_sessions.dart';
import 'package:kasir_kecil/database/seeds/seed_payment_methods.dart';

class BackupService {
  // Menggunakan nama DB dari DatabaseConstants
  static final String _databaseName = DatabaseConstants.databaseName;

  // 💡 DIUBAH: Ekstensi default internal sekarang adalah arsip lengkap .kkcl
  static const String _backupFileName = "kasir_kecil_backup.kkcl";

  final _dbHelper = DatabaseHelperNew.instance;

  // ─────────────────────────────────────────────────────────
  // HELPER FILE & KOMPRESI ZIP
  // ─────────────────────────────────────────────────────────

  /// Mengambil File instance dari database utama yang sedang aktif
  Future<File?> getActiveDatabaseFile() async {
    try {
      final dbPath = await getDatabasesPath();
      final file = File(join(dbPath, _databaseName));
      return await file.exists() ? file : null;
    } catch (e) {
      debugPrint("Error getActiveDatabaseFile: $e");
      return null;
    }
  }

  /// Private Helper: Mengumpulkan DB aktif + Folder Images lalu memanggil ZipUtil
  Future<File?> _generateBackupZipFile() async {
    final activeDbFile = await getActiveDatabaseFile();
    if (activeDbFile == null) return null;

    final appDir = await getApplicationDocumentsDirectory();
    final imagesDir = Directory(join(appDir.path, 'images'));

    // Panggil utilitas zip dengan file & directory target
    return await BackupZipUtil.compressToZip(
      files: [activeDbFile],
      directories: [imagesDir],
    );
  }

  // ─────────────────────────────────────────────────────────
  // BACKUP LOKAL (Arsip ZIP .kkcl Utuh)
  // ─────────────────────────────────────────────────────────

  Future<bool> backupLokal({String trigger = 'manual'}) async {
    try {
      // 1. Buat arsip ZIP utuh terlebih dahulu
      final tempZipFile = await _generateBackupZipFile();

      if (tempZipFile == null) {
        await _dbHelper.backup.saveLog(
          type: 'local',
          trigger: trigger,
          status: 'failed',
          errorMsg: 'Gagal membuat file arsip zip .kkcl',
        );
        return false;
      }

      // Lokasi A: internal app — selalu jalan, tidak perlu izin
      final docDir = await getApplicationDocumentsDirectory();
      final internalBackupFile = File(join(docDir.path, _backupFileName));
      await tempZipFile.copy(internalBackupFile.path);

      // Lokasi B: Downloads publik — hanya saat manual (user yang memicu)
      bool lokalBSukses = false;
      if (trigger == 'manual' && Platform.isAndroid) {
        var status = await Permission.manageExternalStorage.status;
        if (!status.isGranted) {
          status = await Permission.manageExternalStorage.request();
        }

        if (status.isGranted) {
          final targetDir = Directory(
            '/storage/emulated/0/Download/Kasir Kecil',
          );
          if (!await targetDir.exists()) {
            await targetDir.create(recursive: true);
          }

          final now = DateTime.now();
          final timestamp =
              "${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_"
              "${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}";

          final publicFile = File(
            join(targetDir.path, "kasir_kecil_backup_$timestamp.kkcl"),
          );
          await tempZipFile.copy(publicFile.path);
          lokalBSukses = true;
        }
      }

      await _dbHelper.backup.saveLog(
        type: 'local',
        trigger: trigger,
        status: trigger == 'manual'
            ? (lokalBSukses ? 'success' : 'partial')
            : 'success',
        fileRef: internalBackupFile.path,
        fileSize: await internalBackupFile.length(),
        errorMsg: (trigger == 'manual' && !lokalBSukses)
            ? 'Izin storage publik ditolak (lokasi A tetap tersimpan)'
            : null,
      );

      // Bersihkan file zip sementara setelah sukses di-copy
      if (await tempZipFile.exists()) await tempZipFile.delete();

      return true;
    } catch (e) {
      await _dbHelper.backup.saveLog(
        type: 'local',
        trigger: trigger,
        status: 'failed',
        errorMsg: e.toString(),
      );
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────
  // AMBIL BYTES ZIP TERENKRIPSI (untuk dikirim ke cloud)
  // ─────────────────────────────────────────────────────────

  Future<Uint8List?> ambilBytesDbTerenkripsi(String googleUid) async {
    try {
      // 1. Buat file arsip ZIP utuh terlebih dahulu
      final tempZipFile = await _generateBackupZipFile();
      if (tempZipFile == null) return null;

      // 2. Baca bytes dari ZIP utuh (DB + Foto)
      final plainBytes = await tempZipFile.readAsBytes();

      // 3. Enkripsi semua byte tersebut
      final encryptedBytes = await BackupEncryptionHelper.enkripsi(
        plainBytes,
        googleUid,
      );

      // Bersihkan file zip sementara
      if (await tempZipFile.exists()) await tempZipFile.delete();

      return encryptedBytes;
    } catch (e) {
      debugPrint('❌ Gagal enkripsi arsip: $e');
      return null;
    }
  }

  // ─────────────────────────────────────────────────────────
  // RESTORE DARI BYTES TERENKRIPSI (dari cloud)
  // ─────────────────────────────────────────────────────────

  Future<bool> restoreDariBytesCloud(
    Uint8List encryptedBytes,
    String googleUid,
  ) async {
    try {
      // 1. Dekripsi data cloud kembali menjadi bentuk byte ZIP murni
      final plainBytes = await BackupEncryptionHelper.dekripsi(
        encryptedBytes,
        googleUid,
      );

      // 2. Tulis bytes murni ini menjadi file sementara
      final tempDir = await getTemporaryDirectory();
      final tempZipFile = File(join(tempDir.path, 'temp_restore.kkcl'));
      await tempZipFile.writeAsBytes(plainBytes, flush: true);

      // 3. Eksekusi Restore
      final success = await _executeOverwrite(tempZipFile);

      // Bersihkan file sementara
      if (await tempZipFile.exists()) await tempZipFile.delete();

      return success;
    } catch (e) {
      debugPrint('❌ Gagal restore dari cloud: $e');
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────
  // RESTORE LOKAL (.kkcl)
  // ─────────────────────────────────────────────────────────

  Future<bool> restoreLokal() async {
    try {
      final docDir = await getApplicationDocumentsDirectory();
      final internalBackupFile = File(join(docDir.path, _backupFileName));

      if (await internalBackupFile.exists()) {
        return await _executeOverwrite(internalBackupFile);
      }

      final publicFallback = File(
        '/storage/emulated/0/Download/Kasir Kecil/$_backupFileName',
      );
      if (await publicFallback.exists()) {
        return await _executeOverwrite(publicFallback);
      }

      return false;
    } catch (e) {
      debugPrint("Error restoreLokal: $e");
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────
  // RESTORE DARI FILE KUSTOM (FilePicker)
  // ─────────────────────────────────────────────────────────

  Future<bool> restoreFromFile(String filePath) async {
    try {
      final sourceFile = File(filePath);
      if (!await sourceFile.exists()) return false;

      return await _executeOverwrite(sourceFile);
    } catch (e) {
      debugPrint("Error restoreFromFile: $e");
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────
  // HELPER OVERWRITE AMAN (EKSTRAKSI ZIP)
  // ─────────────────────────────────────────────────────────

  Future<bool> _executeOverwrite(File sourceKkclFile) async {
    try {
      // 1. Tutup koneksi aktif agar file DB tidak ter-lock
      await DatabaseCore.instance.closeDatabase();

      // Path target ekstraksi
      final dbPath = await getDatabasesPath();
      final appDir = await getApplicationDocumentsDirectory();

      // 2. Ekstrak ZIP menggunakan lokasi folder yang ditentukan BackupService
      bool isZipExtracted = await BackupZipUtil.extractZip(
        zipFile: sourceKkclFile,
        targetDbPath: dbPath,
        targetAppDocsPath: appDir.path,
      );

      if (!isZipExtracted) {
        throw Exception("Gagal mengekstrak arsip backup.");
      }

      // 3. Buka kembali koneksi baru dengan file DB hasil ekstraksi
      await DatabaseCore.instance.reinitDatabase();

      // 4. Paksa reset security settings di DB baru dan pastikan skema up-to-date
      await _resetSecuritySettings();
      await _ensureSchemaUpToDate();

      return true;
    } catch (e) {
      debugPrint("Gagal overwrite database: $e");
      // Buka ulang database jika gagal di tengah jalan
      await DatabaseCore.instance.reinitDatabase();
      return false;
    }
  }

  Future<void> _resetSecuritySettings() async {
    try {
      final db = await DatabaseHelperNew.instance.security;
      await db.setAppLockEnabled(false);
      await db.setBiometricEnabled(false);

      final pinService = PinService();
      await pinService.deletePin();

      debugPrint("✅ Security settings berhasil di-reset setelah restore.");
    } catch (e) {
      debugPrint("⚠️ Gagal reset security settings: $e");
    }
  }

  // ─────────────────────────────────────────────────────────
  // SCHEMA VALIDATOR
  // ─────────────────────────────────────────────────────────

  // Future<void> _ensureSchemaUpToDate() async {
  //   try {
  //     final db = await DatabaseCore.instance.database;

  //     final tableCheck = await db.rawQuery(
  //       "SELECT name FROM sqlite_master WHERE type='table' AND name='payment_methods'",
  //     );

  //     if (tableCheck.isEmpty) {
  //       await PaymentMethods.create(db);
  //       await SeedPaymentMethods.run(db);
  //       debugPrint(
  //         "✅ Schema Auto-Patch: Tabel 'payment_methods' diciptakan & di-seed.",
  //       );
  //     }

  //     final Map<String, Map<String, String>> requiredSchema = {
  //       'transactions': {
  //         'payment_method_id':
  //             "ALTER TABLE transactions ADD COLUMN payment_method_id TEXT NOT NULL DEFAULT 'cash'",
  //       },
  //     };

  //     for (String tableName in requiredSchema.keys) {
  //       final List<Map<String, dynamic>> columns = await db.rawQuery(
  //         "PRAGMA table_info($tableName)",
  //       );
  //       final existingColumnNames = columns
  //           .map((c) => c['name'] as String)
  //           .toList();

  //       final columnsToCheck = requiredSchema[tableName]!;

  //       for (String requiredColName in columnsToCheck.keys) {
  //         if (!existingColumnNames.contains(requiredColName)) {
  //           final alterQuery = columnsToCheck[requiredColName]!;
  //           await db.execute(alterQuery);
  //           debugPrint(
  //             "✅ Schema Auto-Patch: Kolom '$requiredColName' ditambahkan ke tabel '$tableName'.",
  //           );
  //         }
  //       }
  //     }

  //     await db.execute(
  //       "CREATE INDEX IF NOT EXISTS idx_transactions_payment ON transactions (payment_method_id)",
  //     );
  //   } catch (e) {
  //     debugPrint("⚠️ Gagal menjalankan Schema Validator: $e");
  //   }
  // }

  Future<void> _ensureSchemaUpToDate() async {
    try {
      final db = await DatabaseCore.instance.database;

      // ── Tabel payment_methods (existing) ─────────────────────────
      final tableCheck = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='payment_methods'",
      );
      if (tableCheck.isEmpty) {
        await PaymentMethods.create(db);
        await SeedPaymentMethods.run(db);
        debugPrint(
          "✅ Schema Auto-Patch: Tabel 'payment_methods' diciptakan & di-seed.",
        );
      }

      // ── Tabel daily_sessions (baru) ───────────────────────────────
      final sessionTableCheck = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='daily_sessions'",
      );
      if (sessionTableCheck.isEmpty) {
        await TableDailySessions.create(db);
        debugPrint("✅ Schema Auto-Patch: Tabel 'daily_sessions' diciptakan.");
      }

      // ── Tabel transaction_correction_logs (baru) ──────────────────
      final correctionTableCheck = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='transaction_correction_logs'",
      );
      if (correctionTableCheck.isEmpty) {
        await TableTransactionCorrectionLogs.create(db);
        debugPrint(
          "✅ Schema Auto-Patch: Tabel 'transaction_correction_logs' diciptakan.",
        );
      }

      // ── Kolom baru & existing di transactions, payment_methods, dan loss_logs ──
      final Map<String, Map<String, String>> requiredSchema = {
        'transactions': {
          'payment_method_id':
              "ALTER TABLE transactions ADD COLUMN payment_method_id TEXT NOT NULL DEFAULT 'cash'",
          'session_id':
              "ALTER TABLE transactions ADD COLUMN session_id INTEGER REFERENCES daily_sessions(id) ON DELETE SET NULL",
          'is_locked':
              "ALTER TABLE transactions ADD COLUMN is_locked INTEGER NOT NULL DEFAULT 0",
        },
        'payment_methods': {
          'photo': "ALTER TABLE payment_methods ADD COLUMN photo TEXT",
        },
        // 👇 PATCH BARU: Menambahkan kolom session_id ke loss_logs 👇
        'loss_logs': {
          'session_id':
              "ALTER TABLE loss_logs ADD COLUMN session_id INTEGER REFERENCES daily_sessions(id) ON DELETE SET NULL",
        },
      };

      for (String tableName in requiredSchema.keys) {
        final List<Map<String, dynamic>> columns = await db.rawQuery(
          "PRAGMA table_info($tableName)",
        );
        final existingColumnNames = columns
            .map((c) => c['name'] as String)
            .toList();
        final columnsToCheck = requiredSchema[tableName]!;

        for (String requiredColName in columnsToCheck.keys) {
          if (!existingColumnNames.contains(requiredColName)) {
            final alterQuery = columnsToCheck[requiredColName]!;
            await db.execute(alterQuery);
            debugPrint(
              "✅ Schema Auto-Patch: Kolom '$requiredColName' ditambahkan ke '$tableName'.",
            );
          }
        }
      }

      // ── Index ─────────────────────────────────────────────────────
      await db.execute(
        "CREATE INDEX IF NOT EXISTS idx_transactions_payment ON transactions (payment_method_id)",
      );
      await db.execute(
        "CREATE INDEX IF NOT EXISTS idx_transactions_session ON transactions (session_id)",
      );
      // 👇 Index baru untuk optimasi kueri loss_logs berdasarkan session_id 👇
      await db.execute(
        "CREATE INDEX IF NOT EXISTS idx_loss_session ON loss_logs (session_id)",
      );

      // ── Seed settings baru (kas_model, grace_period_limit, dll) ───
      // await SeedSettings.run(
      //   db,
      // ); // ← aman karena pakai ConflictAlgorithm.ignore
    } catch (e) {
      debugPrint("⚠️ Gagal menjalankan Schema Validator: $e");
    }
  }
}
