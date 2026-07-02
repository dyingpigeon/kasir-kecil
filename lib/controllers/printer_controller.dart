import 'package:flutter/material.dart';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import '../utils/printer_manager.dart'; // Sesuaikan path ini dengan struktur folder aslimu

class PrinterController extends ChangeNotifier {
  bool isConnected = false;
  bool isLoading = false;
  String activePrinterName = "Belum terhubung";

  PrinterController() {
    _syncInitialState();
    _initBluetoothListener();
  }

  /// Sinkronisasi awal dengan status di PrinterManager
  void _syncInitialState() {
    isConnected = PrinterManager.isConnected;
    activePrinterName = PrinterManager.activePrinterName;
    notifyListeners();
  }

  /// Listener otomatis jika tiba-tiba koneksi hardware terputus
  void _initBluetoothListener() {
    BlueThermalPrinter.instance.onStateChanged().listen((state) {
      if (state == BlueThermalPrinter.CONNECTED) {
        isConnected = true;
      } else if (state == BlueThermalPrinter.DISCONNECTED ||
          state == BlueThermalPrinter.DISCONNECT_REQUESTED) {
        isConnected = false;
        activePrinterName = "Belum terhubung";

        // Update juga nilai di Manager agar tetap sinkron
        PrinterManager.isConnected = false;
        PrinterManager.activePrinterName = "Belum terhubung";
      }
      notifyListeners();
    });
  }

  /// Mengambil daftar perangkat
  Future<List<BluetoothDevice>> fetchDevices() async {
    isLoading = true;
    notifyListeners();

    List<BluetoothDevice> devices = await PrinterManager.getPairedDevices();

    isLoading = false;
    notifyListeners();

    return devices;
  }

  /// Menghubungkan ke printer
  Future<bool> connect(BluetoothDevice device) async {
    isLoading = true;
    notifyListeners();

    bool success = await PrinterManager.hubungkanKePrinter(device);

    isConnected = success;
    activePrinterName = PrinterManager.activePrinterName;
    isLoading = false;

    notifyListeners();
    return success;
  }

  /// Cetak halaman uji
  Future<bool> testPrint() async {
    return await PrinterManager.tesCetakTeks();
  }
}
