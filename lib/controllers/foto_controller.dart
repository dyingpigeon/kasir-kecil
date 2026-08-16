import 'dart:io';
import 'package:flutter/material.dart';
import 'package:kasir_kecil/utils/local_storage_util.dart';
import 'package:kasir_kecil/database/database_helper.dart'; // Sesuaikan path db

class FotoController extends ChangeNotifier {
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

  /// Memperbarui foto pada metode pembayaran tertentu
  /// Memproses penyimpanan file QRIS fisik dan update path ke SQLite
  Future<void> simpanFotoQris({
    required String methodId,
    required File foto,
    String? oldPhotoPath,
  }) async {
    try {
      // 1. Jika ada foto lama, hapus fisik file-nya dulu agar memori tidak penuh
      if (oldPhotoPath != null) {
        await LocalStorageUtil.deleteImage(oldPhotoPath);
      }

      // 2. Simpan fisik file gambar secara permanen
      final String savedPath = await LocalStorageUtil.saveQrisImage(foto);

      // 3. Update path-nya ke database payment_methods
      await DatabaseHelperNew.instance.image.updatePaymentMethodPhoto(
        methodId,
        savedPath,
      );

      notifyListeners();
    } catch (e) {
      throw Exception('Gagal menyimpan foto QRIS: $e');
    }
  }

  /// Menghapus foto QRIS fisik beserta record database-nya
  Future<void> hapusFotoQris({
    required String methodId,
    required String photoPath,
  }) async {
    try {
      // 1. Hapus file fisik
      await LocalStorageUtil.deleteImage(photoPath);

      // 2. Kosongkan (NULL) path di database
      await DatabaseHelperNew.instance.image.updatePaymentMethodPhoto(
        methodId,
        null,
      );

      notifyListeners();
    } catch (e) {
      throw Exception('Gagal menghapus foto QRIS: $e');
    }
  }
}
