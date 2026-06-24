import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '/utils/permission_helper.dart';

class ScannerWidget extends StatefulWidget {
  final bool isAktif;
  final Function(String) onBarcodeDetected;

  const ScannerWidget({
    super.key,
    required this.isAktif,
    required this.onBarcodeDetected,
  });

  @override
  State<ScannerWidget> createState() => _ScannerWidgetState();
}

class _ScannerWidgetState extends State<ScannerWidget> {
  bool _hasPermission = false;
  bool _isCheckingPermission = true;

  @override
  void initState() {
    super.initState();
    if (widget.isAktif) {
      _checkAndRequestPermission();
    }
  }

  @override
  void didUpdateWidget(covariant ScannerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Jika status aktif berubah dari mati ke nyala, cek izin lagi
    if (widget.isAktif && !oldWidget.isAktif) {
      _checkAndRequestPermission();
    }
  }

  Future<void> _checkAndRequestPermission() async {
    setState(() {
      _isCheckingPermission = true;
    });

    // 🔴 Memanggil fungsi sakti PermissionHelper yang kita buat kemarin
    bool granted = await PermissionHelper.requestCameraPermission();

    if (mounted) {
      setState(() {
        _hasPermission = granted;
        _isCheckingPermission = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isAktif) return const SizedBox.shrink();

    final colorScheme = Theme.of(context).colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      height: 300, // Mempertahankan tinggi 300 sesuai keinginanmu
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: _buildScannerContent(colorScheme),
      ),
    );
  }

  // Helper widget untuk memisahkan isi konten berdasarkan status izin
  Widget _buildScannerContent(ColorScheme colorScheme) {
    if (_isCheckingPermission) {
      return Center(
        child: CircularProgressIndicator(color: colorScheme.primary),
      );
    }

    if (!_hasPermission) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons
                    .no_photography, // Menggunakan ikon yang kompatibel di semua versi
                color: Colors.white54,
                size: 40,
              ),
              const SizedBox(height: 12),
              const Text(
                "Akses kamera diperlukan untuk scan barcode.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _checkAndRequestPermission,
                child: Text(
                  "Coba Lagi",
                  style: TextStyle(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Jika izin disetujui, tampilkan modul kamera asli
    return MobileScanner(
      controller: MobileScannerController(
        facing: CameraFacing.back,
        torchEnabled: false,
        formats: [
          BarcodeFormat.all,
        ], // Mengizinkan pembacaan segala jenis barcode/QR
      ),
      onDetect: (capture) {
        final List<Barcode> barcodes = capture.barcodes;
        for (final barcode in barcodes) {
          if (barcode.rawValue != null) {
            widget.onBarcodeDetected(barcode.rawValue!);
            break;
          }
        }
      },
    );
  }
}
