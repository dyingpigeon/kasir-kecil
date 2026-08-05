import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class LocalStorageUtil {
  /// Menyalin file sementara dari picker ke direktori permanen aplikasi
  static Future<String> saveReceiptPhoto(File imageFile) async {
    // Ambil direktori dokumen internal aplikasi yang aman
    final directory = await getApplicationDocumentsDirectory();
    final receiptsDir = Directory('${directory.path}/receipts');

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
}
