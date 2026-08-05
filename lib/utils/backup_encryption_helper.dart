// lib/utils/backup_encryption_helper.dart
//
// Helper enkripsi/dekripsi berkas database backup menggunakan AES-256 CBC.
// Kunci turunan dari Google UID pengguna via SHA-256.
//
// FORMAT BERKAS TERENKRIPSI:
//   [16 bytes IV] + [N bytes ciphertext]
//
// Cara pakai:
//   final encrypted = await BackupEncryptionHelper.enkripsi(fileBytes, googleUid);
//   final decrypted = await BackupEncryptionHelper.dekripsi(encryptedBytes, googleUid);

import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'dart:convert';

class BackupEncryptionHelper {
  BackupEncryptionHelper._(); // Tidak boleh diinstansiasi

  static const int _ivLength = 16;

  // ─────────────────────────────────────────────
  // ENKRIPSI
  // ─────────────────────────────────────────────

  /// Enkripsi [plainBytes] menggunakan AES-256 CBC.
  /// [googleUid] digunakan sebagai bahan kunci (di-hash SHA-256 → 32 byte).
  /// Mengembalikan [IV (16 byte)] + [ciphertext].
  static Future<Uint8List> enkripsi(
    Uint8List plainBytes,
    String googleUid,
  ) async {
    final key = _buatKunciDariUid(googleUid);
    final iv = enc.IV.fromSecureRandom(_ivLength);
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));

    final encrypted = encrypter.encryptBytes(plainBytes, iv: iv);

    // Gabungkan: IV (16 byte) + ciphertext
    final result = Uint8List(_ivLength + encrypted.bytes.length);
    result.setRange(0, _ivLength, iv.bytes);
    result.setRange(_ivLength, result.length, encrypted.bytes);

    return result;
  }

  // ─────────────────────────────────────────────
  // DEKRIPSI
  // ─────────────────────────────────────────────

  /// Dekripsi [encryptedBytes] yang dihasilkan oleh [enkripsi].
  /// [googleUid] harus sama dengan yang digunakan saat enkripsi.
  /// Melempar [Exception] jika data korup atau UID salah.
  static Future<Uint8List> dekripsi(
    Uint8List encryptedBytes,
    String googleUid,
  ) async {
    if (encryptedBytes.length <= _ivLength) {
      throw Exception(
        'Data backup tidak valid: terlalu pendek untuk mengandung IV.',
      );
    }

    final key = _buatKunciDariUid(googleUid);

    // Pisahkan IV dan ciphertext
    final iv = enc.IV(encryptedBytes.sublist(0, _ivLength));
    final ciphertext = enc.Encrypted(encryptedBytes.sublist(_ivLength));

    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));

    try {
      final decryptedBytes = encrypter.decryptBytes(ciphertext, iv: iv);
      return Uint8List.fromList(decryptedBytes);
    } catch (e) {
      throw Exception(
        'Gagal mendekripsi backup. Pastikan akun Google yang digunakan sama. Detail: $e',
      );
    }
  }

  // ─────────────────────────────────────────────
  // PRIVATE HELPER
  // ─────────────────────────────────────────────

  /// Buat kunci AES 32-byte dari Google UID via SHA-256.
  static enc.Key _buatKunciDariUid(String googleUid) {
    final digest = sha256.convert(utf8.encode(googleUid));
    return enc.Key(Uint8List.fromList(digest.bytes));
  }
}
