import 'dart:typed_data';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import 'package:flutter/services.dart'; // Untuk rootBundle
import 'package:printing/printing.dart'; // Untuk merender PDF

class PrinterManager {
  // Instance utama dari package blue_thermal_printer
  static final BlueThermalPrinter _bluetooth = BlueThermalPrinter.instance;

  // Flag status koneksi internal aplikasi
  static bool isConnected = false;

  // Menyimpan nama printer yang sedang aktif terhubung untuk ditampilkan di UI
  static String activePrinterName = "Belum terhubung";

  /// Mengambil daftar semua perangkat Bluetooth yang sudah di-pairing di sistem HP
  static Future<List<BluetoothDevice>> getPairedDevices() async {
    try {
      bool? isBluetoothOn = await _bluetooth.isOn;
      if (isBluetoothOn == null || !isBluetoothOn) {
        print("GAGAL: Bluetooth di HP belum dinyalakan!");
        return [];
      }
      return await _bluetooth.getBondedDevices();
    } catch (e) {
      print("GAGAL MENGAMBIL DAFTAR PERANGKAT BLUETOOTH: $e");
      return [];
    }
  }

  /// Menghubungkan ke perangkat Printer SPESIFIK yang dipilih oleh kasir dari list
  static Future<bool> hubungkanKePrinter(BluetoothDevice targetPrinter) async {
    try {
      print("Mencoba memeriksa status Bluetooth sebelum menyambungkan...");

      // 1. Cek status aktif sakelar Bluetooth HP
      bool? isBluetoothOn = await _bluetooth.isOn;
      if (isBluetoothOn == null || !isBluetoothOn) {
        print("GAGAL: Bluetooth di HP belum dinyalakan!");
        return false;
      }

      // 2. [PENANGANAN BUG] Putus koneksi lama jika masih mengunci printer/pipa socket
      bool? isAlreadyConnected = await _bluetooth.isConnected;
      if (isAlreadyConnected == true) {
        print(
          "Printer rupanya masih mengunci sambungan! Memutus koneksi lama untuk di-refresh...",
        );
        await _bluetooth.disconnect();
        // Beri jeda 500ms agar modul hardware internal printer selesai melakukan reset status
        await Future.delayed(const Duration(milliseconds: 500));
      }

      // 3. Membuka pipa koneksi baru ke printer target yang dipilih
      print("Menghubungkan koneksi aktif ke ${targetPrinter.name}...");
      await _bluetooth.connect(targetPrinter);

      // 4. Verifikasi status akhir apakah sambungan sukses dikunci oleh Android
      bool? checkConnect = await _bluetooth.isConnected;
      isConnected = checkConnect ?? false;

      if (isConnected) {
        activePrinterName = targetPrinter.name ?? "Printer Kasir";
        print("✅ BERHASIL TERHUBUNG KE: $activePrinterName");
        return true;
      } else {
        print("❌ KONEKSI GAGAL: Printer tujuan menolak sambungan.");
        activePrinterName = "Belum terhubung";
        return false;
      }
    } catch (e) {
      print("GAGAL EKSEKUSI SAMBUNGAN BLUETOOTH: $e");
      isConnected = false;
      activePrinterName = "Belum terhubung";
      return false;
    }
  }

  /// Menembakkan data byte gambar murni (layout struk hasil dither) ke printer yang aktif
  static Future<bool> cetakGambarStruk(Uint8List imageBytes) async {
    // Pastikan status internal sinkron dengan verifikasi hardware bluetooth aktual
    bool? currentConnection = await _bluetooth.isConnected;
    if (currentConnection == null || !currentConnection) {
      isConnected = false;
      activePrinterName = "Belum terhubung";
      print("Printer belum terhubung atau terputus! Gagal mencetak gambar.");
      return false;
    }

    try {
      // Mengirim array byte gambar mentah ke printer thermal menggunakan instruksi standar ESC/POS
      await _bluetooth.printImageBytes(imageBytes);

      // Memberikan feed spasi kosong 3 baris di akhir cetakan agar posisi struk melewati gerigi sobekan
      await _bluetooth.printNewLine();
      await _bluetooth.printNewLine();
      await _bluetooth.printNewLine();

      print(
        "Berhasil menembakkan ${imageBytes.length} bytes data gambar ke Printer!",
      );
      return true;
    } catch (e) {
      print("GAGAL MENCETAK DATA GAMBAR: $e");
      return false;
    }
  }

  //  Fungsi uji coba tekstual untuk memvalidasi ketajaman jarum/pemanas head thermal
  static Future<bool> tesCetakTeks() async {
    bool? currentConnection = await _bluetooth.isConnected;
    if (currentConnection == null || !currentConnection) {
      isConnected = false;
      activePrinterName = "Belum terhubung";
      print("Printer belum terhubung! Gagal mencetak teks uji coba.");
      return false;
    }

    try {
      // Mengirim rangkaian instruksi baris teks ESC/POS
      await _bluetooth.printNewLine();
      await _bluetooth.printCustom(
        "TES PRINTER BERHASIL!",
        2,
        1,
      ); // Size 2 (Besar), Align Center (1)
      await _bluetooth.printNewLine();
      await _bluetooth.printCustom(
        "Device: $activePrinterName",
        1,
        1,
      ); // Menampilkan nama printer terpilih
      await _bluetooth.printCustom("Aplikasi Kasir Kecil", 1, 1);
      await _bluetooth.printCustom("Koneksi Bluetooth Mulus!", 1, 1);
      await _bluetooth.printNewLine();
      await _bluetooth.printCustom("--------------------------------", 1, 1);

      // Jarak aman potongan kertas struk
      await _bluetooth.printNewLine();
      await _bluetooth.printNewLine();
      await _bluetooth.printNewLine();

      return true;
    } catch (e) {
      print("GAGAL MENCETAK DATA TEKS UJI COBA: $e");
      return false;
    }
  }

  /// Fungsi khusus untuk mencetak Struk Kejutan Ulang Tahun
  static Future<bool> cetakStrukCinta() async {
    bool? currentConnection = await _bluetooth.isConnected;
    if (currentConnection == null || !currentConnection) {
      isConnected = false;
      print("Printer belum terhubung! Gagal mencetak struk cinta.");
      return false;
    }

    try {
      print("Mencetak Struk Cinta...");

      // 1. CETAK TEKS (Menggunakan ESC/POS native agar sangat cepat dan rapi)
      await _bluetooth.printNewLine();
      await _bluetooth.printCustom(
        "================================",
        1,
        1,
      ); // Align Center
      await _bluetooth.printCustom("STRUK CINTA HARI INI", 1, 1);
      await _bluetooth.printCustom("================================", 1, 1);

      await _bluetooth.printCustom(
        "Tanggal    : 19-06-2026",
        1,
        0,
      ); // Align Left
      await _bluetooth.printCustom("Kasir      : Pacarmu <3", 1, 0);
      await _bluetooth.printCustom("No. Trans  : HBD-LOVE-001", 1, 0);
      await _bluetooth.printCustom("================================", 1, 1);

      await _bluetooth.printCustom("1x Ucapan Selamat Ulang Tahun", 1, 0);
      await _bluetooth.printCustom("Rp 0", 1, 2); // Align Right
      await _bluetooth.printNewLine();

      await _bluetooth.printCustom('"Selamat ulang tahun, sayang.', 1, 0);
      await _bluetooth.printCustom('Semoga semua impianmu tercapai,', 1, 0);
      await _bluetooth.printCustom('sehat selalu, dan bahagia', 1, 0);
      await _bluetooth.printCustom('setiap hari. Terima kasih sudah', 1, 0);
      await _bluetooth.printCustom('menjadi bagian terindah dalam', 1, 0);
      await _bluetooth.printCustom('hidupku. Aku sayang kamu. <3"', 1, 0);

      await _bluetooth.printCustom("================================", 1, 1);
      await _bluetooth.printCustom("Total Kasih Sayang: Tak Terhingga", 1, 0);
      await _bluetooth.printCustom("Poin Kebahagiaan  : Seumur Hidup", 1, 0);
      await _bluetooth.printCustom("================================", 1, 1);

      await _bluetooth.printCustom("Terima kasih telah berbelanja", 1, 1);
      await _bluetooth.printCustom("di Hati Aku Store <3", 1, 1);
      await _bluetooth.printCustom("Sampai menua bersama :)", 1, 1);
      await _bluetooth.printCustom("================================", 1, 1);
      await _bluetooth.printNewLine();
      await Future.delayed(const Duration(milliseconds: 1000));

      // 2. CETAK FOTO DARI ASSETS
      print("Memuat foto.png dari assets...");
      final ByteData data = await rootBundle.load('assets/foto.png');
      final Uint8List imageBytes = data.buffer.asUint8List();

      print("Mengirim foto ke printer...");
      // Package blue_thermal_printer akan otomatis mengubah PNG menjadi format hitam putih printer
      await _bluetooth.printImageBytes(imageBytes);

      // 3. JARAK AMAN SOBEKAN KERTAS
      await _bluetooth.printNewLine();
      await _bluetooth.printNewLine();
      await _bluetooth.printNewLine();

      print("Sukses mencetak Struk Cinta!");
      return true;
    } catch (e) {
      print("GAGAL MENCETAK STRUK CINTA: $e");
      return false;
    }
  }

  /// Memutuskan komunikasi data ke perangkat printer secara manual jika kasir ingin logout/tutup aplikasi
  static Future<void> putuskanPrinter() async {
    try {
      await _bluetooth.disconnect();
    } catch (e) {
      print("Error saat memutus bluetooth: $e");
    } finally {
      isConnected = false;
      activePrinterName = "Belum terhubung";
      print("Koneksi printer berhasil diputus secara bersih.");
    }
  }

  /// 🔴 FUNGSI RADAR: Mencari & menghubungkan secara otomatis ke printer default (Pola nama RPP/PT/MPT)
  /// Sangat berguna untuk reconnection instan di layar Transaksi Berhasil tanpa memicu Bottom Sheet
  static Future<bool> hubungkanPrinter() async {
    try {
      print("Mencoba memeriksa koneksi Bluetooth secara otomatis...");

      bool? isBluetoothOn = await _bluetooth.isOn;
      if (isBluetoothOn == null || !isBluetoothOn) {
        print("GAGAL: Bluetooth belum aktif!");
        return false;
      }

      bool? isAlreadyConnected = await _bluetooth.isConnected;
      if (isAlreadyConnected == true) {
        await _bluetooth.disconnect();
        await Future.delayed(const Duration(milliseconds: 500));
      }

      // Ambil daftar yang sudah di-paired sistem HP
      List<BluetoothDevice> devices = await _bluetooth.getBondedDevices();
      if (devices.isEmpty) return false;

      BluetoothDevice? targetPrinter;

      // Cari berdasarkan pola nama thermal printer pasaran
      for (BluetoothDevice device in devices) {
        String name = (device.name ?? "").toUpperCase();
        if (name.contains("RPP") ||
            name.contains("PT-") ||
            name.contains("MPT") ||
            name.contains("PRINTER") ||
            name.contains("THERMAL")) {
          targetPrinter = device;
          break;
        }
      }

      // Fallback jika tidak ada pola nama yang cocok, ambil device paired pertama
      targetPrinter ??= devices.first;

      print("Radar otomatis mengunci printer: ${targetPrinter.name}");
      await _bluetooth.connect(targetPrinter);

      bool? checkConnect = await _bluetooth.isConnected;
      isConnected = checkConnect ?? false;

      if (isConnected) {
        activePrinterName = targetPrinter.name ?? "Printer Kasir";
        print("✅ RADAR OTOMATIS BERHASIL KONEK KE: $activePrinterName");
        return true;
      }
      return false;
    } catch (e) {
      print("GAGAL KONEKSI RADAR OTOMATIS: $e");
      isConnected = false;
      return false;
    }
  }
}
