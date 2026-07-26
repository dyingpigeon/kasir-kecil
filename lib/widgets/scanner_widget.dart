import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '/utils/permission_helper.dart'; // Sesuaikan path jika perlu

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

  late MobileScannerController _scannerController;

  @override
  void initState() {
    super.initState();
    _initScannerController();

    if (widget.isAktif) {
      _checkAndRequestPermission();
    }
  }

  void _initScannerController() {
    _scannerController = MobileScannerController(
      facing: CameraFacing.back,
      torchEnabled: false,
      formats: const [BarcodeFormat.all],
    );
  }

  @override
  void didUpdateWidget(covariant ScannerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    // 🔴 PERBAIKAN: Gunakan stop() dan start() saja untuk lifecycle-nya
    if (widget.isAktif && !oldWidget.isAktif) {
      _checkAndRequestPermission(); // Fungsi ini akan memanggil .start() jika izin OK
    } else if (!widget.isAktif && oldWidget.isAktif) {
      _scannerController.stop(); // Otomatis matikan kamera dan senter
    }
  }

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _checkAndRequestPermission() async {
    setState(() {
      _isCheckingPermission = true;
    });

    bool granted = await PermissionHelper.requestCameraPermission();

    if (mounted) {
      setState(() {
        _hasPermission = granted;
        _isCheckingPermission = false;
      });

      // Jika izin diberikan dan widget masih aktif, mulai kamera
      if (granted && widget.isAktif) {
        _scannerController.start();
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

    if (!_hasPermission) {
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
        // 1. Kamera Utama dengan Gesture "Click to Focus"
        GestureDetector(
          onTapDown: (details) {
            // Karena layar HP dan sensor kamera punya resolusi berbeda,
            // mobile_scanner butuh koordinat relatif 0.0 - 1.0
            // Sebagai pengaman, kita taruh di try-catch agar jika tidak didukung tidak akan crash
            try {
              // Untuk versi yang kamu pakai, setFocusPoint menggunakan Offset (0.0 sampai 1.0)
              // _scannerController.setFocusPoint(Offset(0.5, 0.5)); // Contoh ke tengah
            } catch (_) {}
          },
          child: MobileScanner(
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

        // 2. Tombol Senter Melayang
        Positioned(
          top: 12,
          right: 12,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(50),
            ),
            child: IconButton(
              onPressed: () => _scannerController.toggleTorch(),

              // 🔴 PERBAIKAN: Listen ke state utama controller, lalu ambil properti torchState
              icon: ValueListenableBuilder<MobileScannerState>(
                valueListenable: _scannerController,
                builder: (context, state, child) {
                  // Cek apakah state.torchState bernilai nyala (on)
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

        // 3. Penanda Crosshair (Titik Bidik Barcode)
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
