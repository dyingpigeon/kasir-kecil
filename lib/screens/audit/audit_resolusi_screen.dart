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

  @override
  void initState() {
    super.initState();
    _produkController = context.read<ProdukController>();
  }

  bool _isResolved(Map<String, dynamic> item) {
    // Cek dari activeAuditItems yang sudah di-refresh controller
    final updated = _produkController.activeAuditItems
        .where((i) => i['id'] == item['id'])
        .firstOrNull;
    return (updated?['resolved'] as int? ?? 0) == 1;
  }

  int get _jumlahBelumResolved => _produkController.activeAuditItems
      .where(
        (i) =>
            i['status'] == 'checked' &&
            (i['qty_diff'] as num? ?? 0) != 0 &&
            (i['resolved'] as int? ?? 0) == 0,
      )
      .length;

  Future<void> _tampilkanBottomSheet(Map<String, dynamic> item) async {
    final qtyDiff = (item['qty_diff'] as num).toDouble();
    final isKurang = qtyDiff < 0;
    final productName = item['product_name'] ?? 'Produk';
    final unit = item['unit'] ?? 'pcs';
    final alasanController = TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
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
                  const SnackBar(
                    content: Text('Alasan wajib diisi'),
                    backgroundColor: Colors.red,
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

                if (context.mounted) {
                  Navigator.pop(context);
                  setState(() {}); // refresh list
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Gagal: $e'),
                      backgroundColor: Colors.red,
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
                  // Handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Judul
                  Text(
                    productName,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),

                  // Info selisih
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isKurang
                          ? Colors.orange.shade50
                          : Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isKurang
                            ? Colors.orange.shade200
                            : Colors.blue.shade200,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isKurang ? Icons.trending_down : Icons.trending_up,
                          color: isKurang
                              ? Colors.orange.shade700
                              : Colors.blue.shade700,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isKurang
                              ? 'Stok kurang ${qtyDiff.abs().toInt()} $unit — akan dipotong FIFO'
                              : 'Stok lebih ${qtyDiff.toInt()} $unit — akan ditambah ke batch terbaru',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: isKurang
                                ? Colors.orange.shade700
                                : Colors.blue.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Input alasan
                  Text(
                    isKurang ? 'Alasan *' : 'Alasan (opsional)',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: alasanController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: isKurang
                          ? 'Contoh: Barang rusak, kadaluarsa, selisih hitung...'
                          : 'Contoh: Temuan stok lama, salah input sebelumnya...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: const EdgeInsets.all(12),
                    ),
                    onChanged: (_) => setSheetState(() {}),
                  ),
                  const SizedBox(height: 20),

                  // Tombol
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: isSimpaning ? null : simpan,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: isKurang ? Colors.orange : null,
                      ),
                      child: isSimpaning
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              isKurang
                                  ? 'Koreksi & Potong Stok'
                                  : 'Koreksi & Tambah Stok',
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Resolusi Selisih'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: colorScheme.outlineVariant),
        ),
      ),
      body: ListenableBuilder(
        listenable: _produkController,
        builder: (context, _) {
          final items = widget.itemsSelisih;

          return Column(
            children: [
              // Info banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                color: colorScheme.surfaceContainerLow,
                child: Text(
                  '$_jumlahBelumResolved dari ${items.length} produk belum diselesaikan',
                  style: TextStyle(
                    fontSize: 13,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),

              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final qtyDiff = (item['qty_diff'] as num).toDouble();
                    final isKurang = qtyDiff < 0;
                    final resolved = _isResolved(item);
                    final unit = item['unit'] ?? 'pcs';

                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: resolved
                              ? Colors.green.shade200
                              : colorScheme.outlineVariant,
                        ),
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
                            color: resolved
                                ? Colors.green.shade600
                                : isKurang
                                ? Colors.orange.shade700
                                : Colors.blue.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        trailing: resolved
                            ? Icon(
                                Icons.check_circle,
                                color: Colors.green.shade600,
                              )
                            : Icon(
                                Icons.chevron_right,
                                color: colorScheme.onSurfaceVariant,
                              ),
                        onTap: resolved
                            ? null
                            : () => _tampilkanBottomSheet(item),
                      ),
                    );
                  },
                ),
              ),

              // Tombol selesai
              if (_jumlahBelumResolved == 0)
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('Semua Selesai — Tutup'),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor: Colors.green,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
