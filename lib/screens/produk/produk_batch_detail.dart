// lib/screens/stock/stock_batch_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kasir_kecil/controllers/produk_controller.dart';
// import 'package:kasir_kecil/controllers/foto_nota_controller.dart'; // jika perlu nanti

class StockBatchScreen extends StatefulWidget {
  final int batchId;

  const StockBatchScreen({super.key, required this.batchId});

  @override
  State<StockBatchScreen> createState() => _StockBatchScreenState();
}

class _StockBatchScreenState extends State<StockBatchScreen> {
  Map<String, dynamic>? _batchData;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadBatchDetail();
    });
  }

  Future<void> _loadBatchDetail() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final controller = context.read<ProdukController>();
      final data = await controller.loadBatchDetail(widget.batchId);
      if (!mounted) return;
      setState(() {
        _batchData = data;
        _isLoading = false;
        if (data == null) {
          _errorMessage = 'Batch tidak ditemukan.';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat data batch.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF2C2C2E) : Colors.white;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            size: 18,
            color: colorScheme.onSurface,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Detail Batch",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        centerTitle: true,
      ),
      body: _buildBody(cardColor, colorScheme),
    );
  }

  Widget _buildBody(Color cardColor, ColorScheme colorScheme) {
    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(color: colorScheme.primary),
      );
    }

    if (_errorMessage != null || _batchData == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: colorScheme.error),
              const SizedBox(height: 16),
              Text(
                _errorMessage ?? 'Data tidak tersedia',
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _loadBatchDetail,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: _buildBatchCard(_batchData!, cardColor, colorScheme),
    );
  }

  // ─── CARD DETAIL BATCH ────────────────────────────────────────────────
  Widget _buildBatchCard(
    Map<String, dynamic> batch,
    Color cardColor,
    ColorScheme colorScheme,
  ) {
    // Ekstraksi data
    final barcode = batch['barcode_at_batch'] as String?;
    final purchasePrice = (batch['purchase_price'] as num?)?.toInt() ?? 0;
    final qtyInitial = (batch['qty_initial'] as num?)?.toInt() ?? 0;
    final qtyRemaining = (batch['qty_remaining'] as num?)?.toInt() ?? 0;
    final sellPrice = (batch['sell_price'] as num?)?.toInt();
    final receivedAt = batch['received_at'] as String? ?? '';
    final receiptPhoto = batch['receipt_photo'] as String?;
    final note = batch['note'] as String?;
    final expiredAt = batch['expired_at'] as String?;
    final createdAt = batch['created_at'] as String? ?? '';
    final updatedAt = batch['updated_at'] as String? ?? '';

    // Format tanggal
    String receivedFormatted = _formatDateTime(receivedAt);
    String expiredFormatted = _formatDate(expiredAt);
    String createdFormatted = _formatDateTime(createdAt);
    String updatedFormatted = _formatDateTime(updatedAt);

    // Status kadaluarsa
    bool isExpired = false;
    if (expiredAt != null && expiredAt.isNotEmpty) {
      try {
        final expDate = DateTime.parse(expiredAt);
        isExpired = expDate.isBefore(DateTime.now());
      } catch (_) {}
    }

    // Progress stok
    final progress = qtyInitial > 0
        ? (qtyRemaining / qtyInitial).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withOpacity(0.2)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Barcode batch ──
            if (barcode != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Barcode: $barcode',
                  style: TextStyle(
                    fontSize: 13,
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            const SizedBox(height: 16),

            // ── ID Batch ──
            _buildInfoRow(
              label: 'ID Batch',
              value: '#${batch['id']}',
              colorScheme: colorScheme,
            ),
            const SizedBox(height: 8),

            // ── Harga Beli & Jual ──
            Row(
              children: [
                _buildPriceChip(
                  icon: Icons.download,
                  label: 'Harga Beli',
                  value: 'Rp ${_formatCurrency(purchasePrice)}',
                  colorScheme: colorScheme,
                ),
                const SizedBox(width: 12),
                _buildPriceChip(
                  icon: Icons.upload,
                  label: 'Harga Jual',
                  value: sellPrice != null
                      ? 'Rp ${_formatCurrency(sellPrice)}'
                      : 'Default',
                  colorScheme: colorScheme,
                  isSell: true,
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Stok ──
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Stok: ',
                      style: TextStyle(
                        fontSize: 14,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '$qtyRemaining',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: qtyRemaining <= 2
                            ? Colors.red
                            : colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      ' / $qtyInitial unit',
                      style: TextStyle(
                        fontSize: 14,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: colorScheme.surfaceVariant,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      progress < 0.2 ? Colors.red : colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Tanggal ──
            _buildInfoRow(
              label: 'Diterima',
              value: receivedFormatted,
              colorScheme: colorScheme,
            ),
            const SizedBox(height: 6),
            _buildInfoRow(
              label: 'Kadaluarsa',
              value: expiredFormatted,
              colorScheme: colorScheme,
              valueColor: isExpired ? Colors.red : null,
            ),
            const SizedBox(height: 6),

            // ── Catatan ──
            if (note != null && note.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.notes,
                      size: 16,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        note,
                        style: TextStyle(
                          fontSize: 14,
                          color: colorScheme.onSurface,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),

            // ── Foto Receipt ──
            _buildReceiptPhotoSection(
              receiptPhoto: receiptPhoto,
              batchId: batch['id'],
              colorScheme: colorScheme,
            ),
            const SizedBox(height: 20),

            // ── Info sistem ──
            Divider(color: colorScheme.outline.withOpacity(0.2)),
            const SizedBox(height: 8),
            Text(
              'Dibuat: $createdFormatted',
              style: TextStyle(
                fontSize: 12,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (updatedAt.isNotEmpty)
              Text(
                'Terakhir diubah: $updatedFormatted',
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ─── Helper: Info row ──────────────────────────────────────────────
  Widget _buildInfoRow({
    required String label,
    required String value,
    required ColorScheme colorScheme,
    Color? valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 14, color: colorScheme.onSurfaceVariant),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: valueColor ?? colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  // ─── Helper: Price Chip ────────────────────────────────────────────
  Widget _buildPriceChip({
    required IconData icon,
    required String label,
    required String value,
    required ColorScheme colorScheme,
    bool isSell = false,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isSell
              ? colorScheme.secondaryContainer.withOpacity(0.2)
              : colorScheme.primaryContainer.withOpacity(0.2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 14,
                  color: isSell ? colorScheme.secondary : colorScheme.primary,
                ),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: isSell ? colorScheme.secondary : colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Foto Receipt Section ──────────────────────────────────────────
  Widget _buildReceiptPhotoSection({
    required String? receiptPhoto,
    required int batchId,
    required ColorScheme colorScheme,
  }) {
    final bool hasPhoto = receiptPhoto != null && receiptPhoto.isNotEmpty;

    return Row(
      children: [
        Icon(
          Icons.image_outlined,
          size: 16,
          color: colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 8),
        if (hasPhoto)
          Expanded(
            child: GestureDetector(
              onTap: () => _showPhotoDialog(context, receiptPhoto),
              child: Row(
                children: [
                  // Thumbnail foto
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Image.file(
                      File(receiptPhoto),
                      width: 50,
                      height: 50,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: 50,
                          height: 50,
                          color: colorScheme.surfaceVariant,
                          child: Icon(
                            Icons.broken_image,
                            size: 24,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Tap untuk perbesar',
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          Text(
            'Tidak ada foto receipt',
            style: TextStyle(fontSize: 14, color: colorScheme.onSurfaceVariant),
          ),
      ],
    );
  }

  void _showPhotoDialog(BuildContext context, String photoPath) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  border: Border(
                    bottom: BorderSide(
                      color: Theme.of(
                        context,
                      ).colorScheme.outline.withOpacity(0.2),
                    ),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Foto Receipt',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              // Gambar
              InteractiveViewer(
                minScale: 0.5,
                maxScale: 3.0,
                child: Image.file(
                  File(photoPath),
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 300,
                      width: double.infinity,
                      color: Theme.of(context).colorScheme.surfaceVariant,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.broken_image,
                            size: 48,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Gambar tidak dapat dimuat',
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Formatting helpers ─────────────────────────────────────────────
  String _formatDateTime(String? isoString) {
    if (isoString == null || isoString.isEmpty) return '-';
    try {
      final dt = DateTime.parse(isoString);
      return '${dt.day} ${_monthName(dt.month)} ${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return isoString;
    }
  }

  String _formatDate(String? dateString) {
    if (dateString == null || dateString.isEmpty) return 'Tidak ada';
    try {
      final dt = DateTime.parse(dateString);
      return '${dt.day} ${_monthName(dt.month)} ${dt.year}';
    } catch (_) {
      return dateString;
    }
  }

  String _monthName(int month) {
    const months = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Ags',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return months[month];
  }

  String _formatCurrency(int amount) {
    return amount.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
  }
}
