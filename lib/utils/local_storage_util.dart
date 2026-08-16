import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class LocalStorageUtil {
  /// Menyalin file sementara dari picker ke direktori permanen aplikasi
  static Future<String> saveReceiptPhoto(File imageFile) async {
    // Ambil direktori dokumen internal aplikasi yang aman
    final directory = await getApplicationDocumentsDirectory();
    final receiptsDir = Directory('${directory.path}/images/receipts');

    // Buat folder 'receipts' jika belum ada
    if (!await receiptsDir.exists()) {
      await receiptsDir.create(recursive: true);
    }

    // Buat nama file unik (timestamp + ekstensi asli)
    final fileName =
        'nota_${DateTime.now().millisecondsSinceEpoch}${p.extension(imageFile.path)}';
    final savedImage = await imageFile.copy('${receiptsDir.path}/$fileName');

    // Kembalikan path lengkap file yang baru
    return savedImage.path;
  }

  /// Menyalin file QRIS dari picker ke direktori permanen aplikasi
  static Future<String> saveQrisImage(File imageFile) async {
    final directory = await getApplicationDocumentsDirectory();

    final paymentsMethodDir = Directory('${directory.path}/images/qris');

    // Buat folder jika belum ada
    if (!await paymentsMethodDir.exists()) {
      await paymentsMethodDir.create(recursive: true);
    }

    // Nama file unik berdasarkan timestamp + ekstensi asli
    final fileName =
        'qris_${DateTime.now().millisecondsSinceEpoch}${p.extension(imageFile.path)}';

    final savedImage = await imageFile.copy(
      '${paymentsMethodDir.path}/$fileName',
    );

    return savedImage.path;
  }

  /// Menghapus file QRIS fisik dari penyimpanan internal
  /// Menghapus file gambar secara fisik
  static Future<bool> deleteImage(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }
}
