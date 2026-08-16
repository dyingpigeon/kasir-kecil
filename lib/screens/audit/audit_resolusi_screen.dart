import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kasir_kecil/controllers/produk_controller.dart';

class AuditResolusiScreen extends StatefulWidget {
  final int auditId;
  final List<Map<String, dynamic>> itemsSelisih;

  const AuditResolusiScreen({
    super.key,
    required this.auditId,
    required this.itemsSelisih,
  });

  @override
  State<AuditResolusiScreen> createState() => _AuditResolusiScreenState();
}

class _AuditResolusiScreenState extends State<AuditResolusiScreen> {
  late final ProdukController _produkController;

  /// Simpan ID item yang sudah di‑resolve secara lokal
  final Set<int> _resolvedItemIds = {};

  @override
  void initState() {
    super.initState();
    _produkController = context.read<ProdukController>();
  }

  bool _isResolved(Map<String, dynamic> item) {
    return _resolvedItemIds.contains(item['id'] as int);
  }

  int get _jumlahBelumResolved => widget.itemsSelisih
      .where((i) => !_resolvedItemIds.contains(i['id'] as int))
      .length;

  /// Mencegah keluar sebelum semua selisih di‑resolve
  Future<bool> _onWillPop() async {
    if (_jumlahBelumResolved == 0) return true;

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Belum Semua Terselesaikan'),
        content: Text(
          'Masih ada $_jumlahBelumResolved produk yang belum diberi alasan '
          'perbedaan stok. Harap selesaikan semua selisih sebelum keluar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK, Saya Selesaikan'),
          ),
        ],
      ),
    );
    return false; // Jangan izinkan keluar
  }

  Future<void> _tampilkanBottomSheet(Map<String, dynamic> item) async {
    final colorScheme = Theme.of(context).colorScheme;
    final qtyDiff = (item['qty_diff'] as num).toDouble();
    final isKurang = qtyDiff < 0;
    final productName = item['product_name'] ?? 'Produk';
    final unit = item['unit'] ?? 'pcs';
    final alasanController = TextEditingController();

    final diffColor = isKurang ? colorScheme.tertiary : colorScheme.primary;
    final diffBgColor = isKurang
        ? colorScheme.tertiaryContainer.withOpacity(0.4)
        : colorScheme.primaryContainer.withOpacity(0.3);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            bool isSimpaning = false;

            Future<void> simpan() async {
              if (isKurang && alasanController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Alasan wajib diisi'),
                    backgroundColor: colorScheme.error,
                  ),
                );
                return;
              }

              setSheetState(() => isSimpaning = true);

              try {
                await _produkController.resolusiSelisihAudit(
                  auditId: widget.auditId,
                  auditItemId: item['id'] as int,
                  productId: item['product_id'] as int,
                  qtyDiff: qtyDiff,
                  alasan: alasanController.text.trim().isEmpty
                      ? null
                      : alasanController.text.trim(),
                );

                // ✅ Tandai sebagai resolved secara lokal
                setState(() {
                  _resolvedItemIds.add(item['id'] as int);
                });

                if (context.mounted) {
                  Navigator.pop(context); // Tutup bottom sheet
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Gagal: $e'),
                      backgroundColor: colorScheme.error,
                    ),
                  );
                }
              } finally {
                setSheetState(() => isSimpaning = false);
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    productName,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: diffBgColor,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: diffColor),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isKurang ? Icons.trending_down : Icons.trending_up,
                          color: diffColor,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            isKurang
                                ? 'Stok kurang ${qtyDiff.abs().toInt()} $unit — akan dipotong FIFO'
                                : 'Stok lebih ${qtyDiff.toInt()} $unit — akan ditambah ke batch terbaru',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: diffColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isKurang ? 'Alasan *' : 'Alasan (opsional)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: alasanController,
                    maxLines: 3,
                    style: TextStyle(color: colorScheme.onSurface),
                    decoration: InputDecoration(
                      hintText: isKurang
                          ? 'Contoh: Barang rusak, kadaluarsa, selisih hitung...'
                          : 'Contoh: Temuan stok lama, salah input sebelumnya...',
                      hintStyle: TextStyle(color: colorScheme.outline),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: colorScheme.outline),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: colorScheme.outlineVariant,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: colorScheme.primary,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.all(12),
                    ),
                    onChanged: (_) => setSheetState(() {}),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: isSimpaning ? null : simpan,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: isKurang ? diffColor : null,
                      ),
                      child: isSimpaning
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: isKurang
                                    ? colorScheme.onTertiary
                                    : colorScheme.onPrimary,
                              ),
                            )
                          : Text(
                              isKurang
                                  ? 'Koreksi & Potong Stok'
                                  : 'Koreksi & Tambah Stok',
                              style: TextStyle(
                                color: isKurang
                                    ? colorScheme.onTertiary
                                    : colorScheme.onPrimary,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final allowed = await _onWillPop();
        if (allowed && context.mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        backgroundColor: colorScheme.surface,
        appBar: AppBar(
          backgroundColor: colorScheme.surface,
          elevation: 0,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new,
              size: 18,
              color: colorScheme.onSurface,
            ),
            onPressed: () async {
              final allowed = await _onWillPop();
              if (allowed && context.mounted) {
                Navigator.pop(context);
              }
            },
          ),
          title: Text(
            'Resolusi Selisih',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          centerTitle: true,
          actions: [
            TextButton.icon(
              onPressed: () async {
                final allowed = await _onWillPop();
                if (allowed && context.mounted) {
                  Navigator.pop(context);
                }
              },
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Selesai'),
              style: TextButton.styleFrom(foregroundColor: colorScheme.primary),
            ),
          ],
        ),
        body: Column(
          children: [
            // Info banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: colorScheme.surfaceContainerLow,
              child: Text(
                '$_jumlahBelumResolved dari ${widget.itemsSelisih.length} produk belum diselesaikan',
                style: TextStyle(
                  fontSize: 13,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: widget.itemsSelisih.length,
                itemBuilder: (context, index) {
                  final item = widget.itemsSelisih[index];
                  final qtyDiff = (item['qty_diff'] as num).toDouble();
                  final isKurang = qtyDiff < 0;
                  final resolved = _isResolved(item);
                  final unit = item['unit'] ?? 'pcs';

                  final Color borderColor;
                  final Color textColor;
                  final Widget? trailing;

                  if (resolved) {
                    borderColor = colorScheme.primary.withOpacity(0.4);
                    textColor = colorScheme.primary;
                    trailing = Icon(
                      Icons.check_circle,
                      color: colorScheme.primary,
                    );
                  } else {
                    borderColor = colorScheme.outlineVariant;
                    textColor = isKurang
                        ? colorScheme.tertiary
                        : colorScheme.primary;
                    trailing = Icon(
                      Icons.chevron_right,
                      color: colorScheme.onSurfaceVariant,
                    );
                  }

                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: borderColor),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      title: Text(
                        item['product_name'] ?? 'Produk',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: resolved
                              ? colorScheme.onSurfaceVariant
                              : colorScheme.onSurface,
                        ),
                      ),
                      subtitle: Text(
                        'Selisih ${qtyDiff > 0 ? "+" : ""}${qtyDiff.toInt()} $unit',
                        style: TextStyle(
                          fontSize: 13,
                          color: textColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      trailing: trailing,
                      onTap: resolved
                          ? null
                          : () => _tampilkanBottomSheet(item),
                    ),
                  );
                },
              ),
            ),
            // Tombol Selesai bawah
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      final allowed = await _onWillPop();
                      if (allowed && context.mounted) {
                        Navigator.pop(context);
                      }
                    },
                    icon: Icon(
                      _jumlahBelumResolved == 0
                          ? Icons.check_circle_outline
                          : Icons.warning_amber_rounded,
                    ),
                    label: Text(
                      _jumlahBelumResolved == 0
                          ? 'Semua Selesai — Tutup'
                          : 'Selesaikan Semua Selisih',
                    ),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: _jumlahBelumResolved == 0
                          ? colorScheme.primary
                          : colorScheme.tertiary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
