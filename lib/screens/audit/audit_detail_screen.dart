import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:kasir_kecil/controllers/produk_controller.dart';

class AuditDetailScreen extends StatefulWidget {
  final int auditItemId;

  const AuditDetailScreen({super.key, required this.auditItemId});

  @override
  State<AuditDetailScreen> createState() => _AuditDetailScreenState();
}

class _AuditDetailScreenState extends State<AuditDetailScreen> {
  late final ProdukController _produkController;
  final TextEditingController _qtyController = TextEditingController();
  final FocusNode _qtyFocusNode = FocusNode();
  bool _isSubmitting = false;
  late Map<String, dynamic> _item;

  @override
  void initState() {
    super.initState();
    _produkController = context.read<ProdukController>();
    _produkController.setCurrentAuditItem(widget.auditItemId);
    // Guard: kalau item tidak ditemukan, screen akan pop sendiri
    final item = _produkController.currentAuditItem;
    if (item == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
      return;
    }

    _item = Map<String, dynamic>.from(item);

    // Pre-fill dengan qty physical jika sudah ada
    final qtyPhysical = _item['qty_physical'];
    if (qtyPhysical != null) {
      _qtyController.text = (qtyPhysical as num).toInt().toString();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _item['status'] == 'pending') {
        _qtyFocusNode.requestFocus();
      }
    });
  }

  double get _qtySystem => (_item['qty_system'] as num?)?.toDouble() ?? 0.0;
  String get _productName => _item['product_name']?.toString() ?? 'Produk';
  String get _unit => _item['unit']?.toString() ?? 'pcs';

  double? get _qtyPhysical {
    final text = _qtyController.text.trim();
    if (text.isEmpty) return null;
    return double.tryParse(text);
  }

  double? get _selisih {
    if (_qtyPhysical == null) return null;
    return _qtyPhysical! - _qtySystem;
  }

  bool get _isValid => _qtyPhysical != null && _qtyPhysical! >= 0;
  bool get _isChecked => _item['status'] == 'checked';
  bool get _isSkipped => _item['status'] == 'skipped';

  Future<void> _simpanDanKembali() async {
    if (!_isValid || _isSubmitting) return;

    setState(() => _isSubmitting = true);

    try {
      await _produkController.submitAuditItem(
        auditId: _produkController.activeAuditId!,
        auditItemId: _item['id'] as int,
        productId: _item['product_id'] as int,
        qtySystem: _qtySystem,
        qtyPhysical: _qtyPhysical!,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _selisih == 0
                  ? '✅ Stok sesuai, data tersimpan'
                  : '⚠️ Selisih ${_selisih! > 0 ? "+" : ""}${_selisih!.toInt()} $_unit tercatat',
            ),
            backgroundColor: _selisih == 0 ? Colors.green : Colors.orange,
            duration: const Duration(seconds: 2),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _lewati() async {
    if (_isSubmitting) return;

    setState(() => _isSubmitting = true);

    try {
      await _produkController.lewatiAuditItem(
        auditId: _produkController.activeAuditId!,
        auditItemId: _item['id'] as int,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Produk dilewati'),
            duration: Duration(seconds: 1),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _productName,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            Text(
              '$_unit · Audit fisik',
              style: TextStyle(
                fontSize: 12,
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ==========================================
              // STATUS SAAT INI (JIKA SUDAH DICEK/LEWATI)
              // ==========================================
              if (_isChecked || _isSkipped)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: _isChecked
                        ? (_selisih == 0
                              ? Colors.green.shade50
                              : Colors.orange.shade50)
                        : Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _isChecked
                          ? (_selisih == 0
                                ? Colors.green.shade200
                                : Colors.orange.shade200)
                          : Colors.grey.shade300,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _isChecked
                            ? (_selisih == 0
                                  ? Icons.check_circle
                                  : Icons.warning_amber_rounded)
                            : Icons.skip_next,
                        color: _isChecked
                            ? (_selisih == 0
                                  ? Colors.green.shade700
                                  : Colors.orange.shade700)
                            : Colors.grey.shade600,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _isChecked
                              ? (_selisih == 0
                                    ? 'Sudah dicek - Stok sesuai'
                                    : 'Sudah dicek - Selisih ${_selisih! > 0 ? "+" : ""}${_selisih!.toInt()} $_unit')
                              : 'Produk ini dilewati',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: _isChecked
                                ? (_selisih == 0
                                      ? Colors.green.shade700
                                      : Colors.orange.shade700)
                                : Colors.grey.shade600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // ==========================================
              // KARTU INPUT UTAMA
              // ==========================================
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: colorScheme.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      // Header
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Stok sistem',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${_qtySystem.toInt()} $_unit',
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward,
                            size: 32,
                            color: colorScheme.primary,
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  'Hitung fisik',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                SizedBox(
                                  width: 120,
                                  child: TextField(
                                    controller: _qtyController,
                                    focusNode: _qtyFocusNode,
                                    keyboardType: TextInputType.number,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: _selisih != null && _selisih != 0
                                          ? Colors.orange.shade700
                                          : colorScheme.primary,
                                    ),
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    decoration: InputDecoration(
                                      hintText: '0',
                                      hintStyle: TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.bold,
                                        color: colorScheme.outline,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color:
                                              _selisih != null && _selisih != 0
                                              ? Colors.orange.shade400
                                              : colorScheme.outline,
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: colorScheme.primary,
                                          width: 2,
                                        ),
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 12,
                                          ),
                                    ),
                                    onChanged: (_) => setState(() {}),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      // Selisih indicator
                      if (_selisih != null && _selisih != 0) ...[
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.orange.shade200),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _selisih! < 0
                                    ? Icons.trending_down
                                    : Icons.trending_up,
                                color: Colors.orange.shade700,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Selisih ${_selisih! > 0 ? "+" : ""}${_selisih!.toInt()} $_unit',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.orange.shade700,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _selisih! < 0 ? '⚠️ Kurang' : '📦 Lebih',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.orange.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      // Selisih = 0
                      if (_selisih == 0 && _qtyPhysical != null) ...[
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.green.shade200),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.check_circle_outline,
                                color: Colors.green.shade700,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '✅ Stok sesuai',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.green.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // ==========================================
              // TOMBOL AKSI
              // ==========================================
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isSubmitting ? null : _lewati,
                      icon: const Icon(Icons.skip_next),
                      label: Text(_isSkipped ? 'Sudah Dilewati' : 'Lewati'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: (!_isValid || _isSubmitting)
                          ? null
                          : _simpanDanKembali,
                      icon: _isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Icon(_isChecked ? Icons.check : Icons.save),
                      label: Text(
                        _isChecked ? 'Simpan Perubahan' : 'Simpan & Kembali',
                      ),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        backgroundColor: _isChecked ? Colors.orange : null,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Info tambahan
              if (_isChecked || _isSkipped)
                Text(
                  '* Anda dapat mengubah input fisik dan menyimpan kembali',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _qtyController.dispose();
    _qtyFocusNode.dispose();
    _produkController.clearCurrentAuditItem();
    super.dispose();
  }
}
