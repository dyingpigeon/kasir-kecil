import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class BackupZipUtil {
  /// 1. KOMPRESI: Menerima daftar File & Directory -> Menghasilkan 1 File ZIP (.kkcl)
  static Future<File?> compressToZip({
    required List<File> files,
    required List<Directory> directories,
  }) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final String zipPath = p.join(
        tempDir.path,
        'temp_backup_$timestamp.kkcl',
      );

      final encoder = ZipFileEncoder();
      encoder.create(zipPath);

      // A. Masukkan File tunggal (misal: kasir_kecil.db)
      for (final file in files) {
        if (await file.exists()) {
          final fileName = p.basename(file.path);
          await encoder.addFile(file, fileName);
        }
      }

      // B. Masukkan Directory (misal: folder images)
      for (final dir in directories) {
        if (await dir.exists()) {
          await encoder.addDirectory(dir, includeDirName: true);
        }
      }

      encoder.close();
      return File(zipPath);
    } catch (e) {
      print('Error compressToZip: $e');
      return null;
    }
  }

  /// 2. EKSTRAKSI: Mengekstrak File ZIP ke folder tujuan tertentu
  static Future<bool> extractZip({
    required File zipFile,
    required String targetDbPath,
    required String targetAppDocsPath,
  }) async {
    try {
      final bytes = await zipFile.readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);

      for (final file in archive) {
        String destinationPath;

        // Jika filenya adalah DB -> masukkan ke folder SQLite
        if (file.name.endsWith('.db')) {
          destinationPath = p.join(targetDbPath, file.name);
        } else {
          // Selain DB (folder images/foto) -> masukkan ke App Documents
          destinationPath = p.join(targetAppDocsPath, file.name);
        }

        if (file.isFile) {
          final outFile = File(destinationPath);
          await outFile.parent.create(recursive: true);
          await outFile.writeAsBytes(file.content as List<int>, flush: true);
        } else {
          await Directory(destinationPath).create(recursive: true);
        }
      }
      return true;
    } catch (e) {
      print('Error extractZip: $e');
      return false;
    }
  }
}
