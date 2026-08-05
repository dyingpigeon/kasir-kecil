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

  MobileScannerController? _scannerController;

  @override
  void initState() {
    super.initState();
    if (widget.isAktif) {
      _checkAndRequestPermission();
    }
  }

  void _initScannerController() {
    // Matikan controller lama jika ada
    _scannerController?.dispose();

    // PERBAIKAN 1: Matikan autoStart bawaan agar tidak dikendalikan ganda oleh pustaka
    _scannerController = MobileScannerController(
      autoStart: false,
      facing: CameraFacing.back,
      torchEnabled: false,
      formats: const [BarcodeFormat.all],
    );
  }

  @override
  void didUpdateWidget(covariant ScannerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    // PERBAIKAN 2: Jika status berubah aktif -> minta izin lalu inisialisasi controller
    if (widget.isAktif && !oldWidget.isAktif) {
      _checkAndRequestPermission();
    } else if (!widget.isAktif && oldWidget.isAktif) {
      // Jika dinonaktifkan, cukup dispose controller dengan aman
      _stopAndDisposeController();
    }
  }

  void _stopAndDisposeController() {
    _scannerController?.dispose();
    _scannerController = null;
  }

  @override
  void dispose() {
    _stopAndDisposeController();
    super.dispose();
  }

  Future<void> _checkAndRequestPermission() async {
    setState(() {
      _isCheckingPermission = true;
    });

    bool granted = await PermissionHelper.requestCameraPermission();

    if (!mounted) return;

    setState(() {
      _hasPermission = granted;
      _isCheckingPermission = false;
    });

    if (granted && widget.isAktif) {
      _initScannerController();

      // PERBAIKAN 3: Bungkus start() dengan try-catch & periksa status controller
      try {
        await _scannerController?.start();
      } catch (e) {
        debugPrint("Kamera start dibatalkan karena toggle cepat: $e");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isAktif) return const SizedBox.shrink();

    final colorScheme = Theme.of(context).colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      height: 300,
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant.withOpacity(0.3)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: _buildScannerContent(colorScheme),
      ),
    );
  }

  Widget _buildScannerContent(ColorScheme colorScheme) {
    if (_isCheckingPermission) {
      return Center(
        child: CircularProgressIndicator(color: colorScheme.primary),
      );
    }

    if (!_hasPermission || _scannerController == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.no_photography, color: Colors.white54, size: 40),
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

    return Stack(
      children: [
        // Kamera Utama
        GestureDetector(
          onTapDown: (_) {},
          child: MobileScanner(
            // PERBAIKAN 4: Tambahkan UniqueKey agar Flutter membuat ulang texture native saat kamera di-toggle
            key: UniqueKey(),
            controller: _scannerController,
            onDetect: (capture) {
              final List<Barcode> barcodes = capture.barcodes;
              for (final barcode in barcodes) {
                if (barcode.rawValue != null) {
                  widget.onBarcodeDetected(barcode.rawValue!);
                  break;
                }
              }
            },
          ),
        ),

        // Tombol Senter
        Positioned(
          top: 12,
          right: 12,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(50),
            ),
            child: IconButton(
              onPressed: () => _scannerController?.toggleTorch(),
              icon: ValueListenableBuilder<MobileScannerState>(
                valueListenable: _scannerController!,
                builder: (context, state, child) {
                  if (state.torchState == TorchState.on) {
                    return const Icon(
                      Icons.flashlight_on,
                      color: Colors.yellowAccent,
                      size: 20,
                    );
                  }
                  return const Icon(
                    Icons.flashlight_off,
                    color: Colors.white,
                    size: 20,
                  );
                },
              ),
            ),
          ),
        ),

        // Crosshair
        Center(
          child: Container(
            width: 200,
            height: 100,
            decoration: BoxDecoration(
              border: Border.all(
                color: Colors.redAccent.withOpacity(0.5),
                width: 2,
              ),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ],
    );
  }
}
