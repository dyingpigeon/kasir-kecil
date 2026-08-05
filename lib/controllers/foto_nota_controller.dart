import 'dart:io';
import 'package:flutter/material.dart';
import 'package:kasir_kecil/utils/local_storage_util.dart';
import 'package:kasir_kecil/database/database_helper.dart'; // Sesuaikan path db

class FotoNotaController extends ChangeNotifier {
  /// Memproses penyimpanan file secara fisik dan update path ke SQLite
  Future<void> simpanFotoNota({
    required int batchId,
    required File foto,
  }) async {
    try {
      // 1. Simpan fisik file gambar secara permanen
      final String savedPath = await LocalStorageUtil.saveReceiptPhoto(foto);

      // 2. Update path-nya ke database
      await DatabaseHelperNew.instance.image.updateReceiptPhoto(
        batchId,
        savedPath,
      ); // Sesuaikan pemanggilan query Anda
    } catch (e) {
      // Handle error jika diperlukan, atau lempar ulang agar ditangkap di UI
      throw Exception('Gagal menyimpan foto nota: $e');
    }
  }
}
