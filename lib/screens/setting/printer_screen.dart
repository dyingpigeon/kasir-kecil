import 'package:flutter/material.dart';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import '/utils/printer_manager.dart'; // Pastikan path import ini sesuai dengan foldermu

class PrinterScreen extends StatefulWidget {
  const PrinterScreen({super.key});

  @override
  State<PrinterScreen> createState() => _PrinterScreenState();
}

class _PrinterScreenState extends State<PrinterScreen> {
  bool _isConnected = false;
  bool _isLoading = false;
  String _printerName = "Belum terhubung";

  @override
  void initState() {
    super.initState();
    _checkStatus();
  }

  void _checkStatus() {
    setState(() {
      _isConnected = PrinterManager.isConnected;
      _printerName = PrinterManager.activePrinterName;
    });
  }

  /// Memunculkan daftar Bluetooth yang paired
  Future<void> _showPrinterList() async {
    setState(() => _isLoading = true);

    // Ambil daftar device dari Manager
    List<BluetoothDevice> devices = await PrinterManager.getPairedDevices();

    setState(() => _isLoading = false);

    if (devices.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '❌ Tidak ada perangkat Bluetooth ter-pairing atau BT mati.',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    if (!mounted) return;

    // Munculkan Bottom Sheet dengan tema dinamis
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        final bottomSheetColorScheme = Theme.of(context).colorScheme;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 8.0,
                ),
                child: Text(
                  "Pilih Printer",
                  style: TextStyle(
                    color: bottomSheetColorScheme.onSurface,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Divider(color: bottomSheetColorScheme.outlineVariant, height: 1),
              // List device
              Expanded(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: devices.length,
                  itemBuilder: (context, index) {
                    BluetoothDevice device = devices[index];
                    return ListTile(
                      leading: Icon(
                        Icons.bluetooth,
                        color: bottomSheetColorScheme.primary,
                      ),
                      title: Text(
                        device.name ?? 'Perangkat Tak Dikenal',
                        style: TextStyle(
                          color: bottomSheetColorScheme.onSurface,
                        ),
                      ),
                      subtitle: Text(
                        device.address ?? '',
                        style: TextStyle(
                          color: bottomSheetColorScheme.onSurfaceVariant,
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(context); // Tutup menu list
                        _connectToSelectedDevice(device); // Lakukan koneksi
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Menghubungkan ke device yang diklik dari Bottom Sheet
  Future<void> _connectToSelectedDevice(BluetoothDevice device) async {
    setState(() => _isLoading = true);

    bool sukses = await PrinterManager.hubungkanKePrinter(device);

    setState(() {
      _isConnected = sukses;
      _isLoading = false;
      _printerName = PrinterManager.activePrinterName;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            sukses
                ? '✅ Berhasil terhubung ke ${device.name}'
                : '❌ Gagal Terhubung ke ${device.name}',
          ),
          backgroundColor: sukses ? Colors.green : Colors.red,
        ),
      );
    }
  }

  Future<void> _handleTestPrint() async {
    if (!_isConnected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('❌ Hubungkan printer terlebih dahulu.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    bool sukses = await PrinterManager.cetakStrukCinta();
    if (mounted && sukses) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🖨️ Mencetak halaman uji coba...'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // 🔴 Mengambil palet warna dari Tema Sistem (Sama seperti ProdukDetailScreen)
    final colorScheme = Theme.of(context).colorScheme;
    final backgroundColor = colorScheme.surface;
    final cardColor = colorScheme.surfaceContainerHighest;
    final primaryColor = colorScheme.primary;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: colorScheme.onSurface),
        title: Text(
          'Printer',
          style: TextStyle(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            size: 18,
            color: colorScheme.onSurface,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: primaryColor))
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'PRINTER DEFAULT',
                    style: TextStyle(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ── KARTU STATUS PRINTER (Meniru gaya ProdukDetailScreen) ──
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(16), // Radius 16
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 45,
                          height: 45,
                          decoration: BoxDecoration(
                            // Warna background icon dinamis dari primary container
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.print_outlined,
                            color: colorScheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Nama printer dinamis
                              Text(
                                _printerName,
                                style: TextStyle(
                                  color: colorScheme.onSurface,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Text(
                                    _isConnected ? 'Terhubung' : 'Terputus',
                                    style: TextStyle(
                                      color: _isConnected
                                          ? Colors.green
                                          : Colors.red,
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    _isConnected
                                        ? ' · siap cetak'
                                        : ' · tidak aktif',
                                    style: TextStyle(
                                      color: colorScheme.onSurfaceVariant,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // ── TOMBOL AKSI ──
                  Center(
                    child: TextButton(
                      onPressed: _showPrinterList,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                      ),
                      child: Text(
                        'Cari printer lain',
                        style: TextStyle(
                          color: primaryColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  Center(
                    child: TextButton(
                      onPressed: _handleTestPrint,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                      ),
                      child: Text(
                        'Cetak halaman uji',
                        style: TextStyle(
                          color: primaryColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // ── DESKRIPSI FOOTER ──
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Text(
                      'Printer default ini dipakai otomatis saat cetak struk. Bisa diganti sementara dari layar pratinjau struk.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
