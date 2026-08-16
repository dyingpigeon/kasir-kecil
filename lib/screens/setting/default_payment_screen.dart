// lib/screens/settings/default_payment_setting_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';

import 'package:kasir_kecil/controllers/app_setting_controller.dart';
import 'package:kasir_kecil/controllers/foto_controller.dart';
import 'package:kasir_kecil/utils/local_storage_util.dart'; // Sesuaikan path

class DefaultPaymentSettingScreen extends StatefulWidget {
  const DefaultPaymentSettingScreen({super.key});

  @override
  State<DefaultPaymentSettingScreen> createState() =>
      _DefaultPaymentSettingScreenState();
}

class _DefaultPaymentSettingScreenState
    extends State<DefaultPaymentSettingScreen> {
  final FotoController _fotoController = FotoController();
  String? _selectedMethod;
  bool _isSaving = false;
  bool _isProcessingImage = false; // Indikator saat proses unggah gambar

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final controller = context.read<AppSettingController>();
      controller.fetchActivePaymentMethods();
      setState(() {
        _selectedMethod = controller.defaultPaymentMethod;
      });
    });
  }

  Future<void> _handleSave() async {
    if (_selectedMethod == null) return;

    setState(() => _isSaving = true);

    final controller = context.read<AppSettingController>();
    await controller.updateDefaultPaymentMethod(_selectedMethod!);

    if (!mounted) return;

    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Default metode pembayaran berhasil disimpan!'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 2),
      ),
    );

    Navigator.pop(context);
  }

  // ─── FUNGSI UNGGAH FOTO (PANGGIL FOTO CONTROLLER) ───────────────
  Future<void> _pickAndSaveQrisImage(
    String methodId,
    String? oldPhotoPath,
  ) async {
    setState(() => _isProcessingImage = true);

    try {
      final picker = ImagePicker();
      final XFile? pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1024,
      );

      if (pickedFile != null && mounted) {
        // 1. Eksekusi lewat FotoController yang sudah ada
        await _fotoController.simpanFotoQris(
          methodId: methodId,
          foto: File(pickedFile.path),
          oldPhotoPath: oldPhotoPath,
        );

        // 2. Refresh data UI
        if (mounted) {
          await context
              .read<AppSettingController>()
              .fetchActivePaymentMethods();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal memilih foto: $e')));
      }
    } finally {
      if (mounted) setState(() => _isProcessingImage = false);
    }
  }

  // ─── FUNGSI HAPUS FOTO (PANGGIL FOTO CONTROLLER) ────────────────
  Future<void> _removeQrisImage(String methodId, String photoPath) async {
    setState(() => _isProcessingImage = true);

    try {
      // 1. Eksekusi hapus lewat FotoController
      await _fotoController.hapusFotoQris(
        methodId: methodId,
        photoPath: photoPath,
      );

      // 2. Refresh data UI
      if (mounted) {
        await context.read<AppSettingController>().fetchActivePaymentMethods();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal menghapus foto: $e')));
      }
    } finally {
      if (mounted) setState(() => _isProcessingImage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingController = context.watch<AppSettingController>();
    final methods = settingController.activePaymentMethods;

    // Sinkronisasi awal jika state lokal masih null
    _selectedMethod ??= settingController.defaultPaymentMethod;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Default Pembayaran'),
        actions: [
          IconButton(
            icon: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check),
            tooltip: 'Simpan',
            onPressed: _isSaving ? null : _handleSave,
          ),
        ],
      ),
      body: settingController.isLoading || _isProcessingImage
          ? const Center(child: CircularProgressIndicator())
          : methods.isEmpty
          ? const Center(child: Text('Tidak ada metode pembayaran aktif.'))
          : ListView.separated(
              padding: const EdgeInsets.all(8.0),
              itemCount: methods.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final item = methods[index];
                final String id = item['id'].toString();
                final String name = item['name'].toString();
                final String type = item['type'].toString();
                final String? photoPath = item['photo'] as String?;

                final bool isSelected = id == _selectedMethod;
                final bool isDigital = type.toLowerCase() == 'digital';

                return Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: isSelected
                          ? colorScheme.primary
                          : colorScheme.outlineVariant.withOpacity(0.5),
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 1. BAGIAN RADIO LIST TILE UTAMA
                        RadioListTile<String>(
                          value: id,
                          groupValue: _selectedMethod,
                          title: Text(
                            name,
                            style: TextStyle(
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                          subtitle: Text('Tipe: ${type.toUpperCase()}'),
                          secondary: Icon(
                            _getIconForType(type),
                            color: isSelected
                                ? colorScheme.primary
                                : Colors.grey,
                          ),
                          onChanged: (String? value) {
                            if (value != null) {
                              setState(() {
                                _selectedMethod = value;
                              });
                            }
                          },
                        ),

                        // 2. BAGIAN KHUSUS UNGGAH FOTO (JIKA DIGITAL)
                        if (isDigital) ...[
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 16.0),
                            child: Divider(height: 1),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // A. Thumbnail Foto
                                Container(
                                  width: 70,
                                  height: 70,
                                  decoration: BoxDecoration(
                                    color: colorScheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: colorScheme.outlineVariant,
                                    ),
                                  ),
                                  child:
                                      photoPath != null &&
                                          File(photoPath).existsSync()
                                      ? ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          child: Image.file(
                                            File(photoPath),
                                            fit: BoxFit.cover,
                                          ),
                                        )
                                      : Icon(
                                          Icons.qr_code_2,
                                          size: 32,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                ),
                                const SizedBox(width: 16),

                                // B. Tombol Aksi Foto
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Foto QRIS / Barcode",
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          ElevatedButton.icon(
                                            onPressed: () =>
                                                _pickAndSaveQrisImage(
                                                  id,
                                                  photoPath,
                                                ),
                                            icon: Icon(
                                              photoPath == null
                                                  ? Icons
                                                        .add_photo_alternate_outlined
                                                  : Icons.edit_outlined,
                                              size: 16,
                                            ),
                                            label: Text(
                                              photoPath == null
                                                  ? "Tambah"
                                                  : "Ubah",
                                            ),
                                            style: ElevatedButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                  ),
                                              visualDensity:
                                                  VisualDensity.compact,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          if (photoPath != null)
                                            OutlinedButton.icon(
                                              onPressed: () => _removeQrisImage(
                                                id,
                                                photoPath,
                                              ),
                                              icon: const Icon(
                                                Icons.delete_outline,
                                                size: 16,
                                              ),
                                              label: const Text("Hapus"),
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor:
                                                    colorScheme.error,
                                                side: BorderSide(
                                                  color: colorScheme.error,
                                                ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 12,
                                                    ),
                                                visualDensity:
                                                    VisualDensity.compact,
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
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  IconData _getIconForType(String type) {
    switch (type.toLowerCase()) {
      case 'cash':
        return Icons.payments_outlined;
      case 'digital':
        return Icons.qr_code_scanner;
      case 'card':
        return Icons.credit_card;
      default:
        return Icons.account_balance_wallet_outlined;
    }
  }
}
