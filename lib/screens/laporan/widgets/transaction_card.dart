import 'package:flutter/material.dart';

// ==========================================
// KARTU TRANSAKSI
// ==========================================
class TransactionCard extends StatelessWidget {
  final Map<String, dynamic> trx;

  const TransactionCard({super.key, required this.trx});

  // Helper konversi angka ke format Rupiah ringkas
  String _formatRupiah(dynamic value) {
    if (value == null) return 'Rp 0';
    if (value is String) return value; // Jika sudah terformat angka di query

    final num numValue = value is num
        ? value
        : (num.tryParse(value.toString()) ?? 0);
    return 'Rp ${numValue.toStringAsFixed(0)}';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // 1. Ekstrak & Amankan nilai-nilai dari Map
    final String invoice = (trx['invoice_number'] ?? trx['id'] ?? '-')
        .toString();
    final String timeOnly = (trx['time_only'] ?? trx['time'] ?? '-').toString();
    final String desc = (trx['desc'] ?? 'Transaksi Penjualan').toString();
    final String rawStatus = (trx['status'] ?? 'completed')
        .toString()
        .toLowerCase();

    // Format nominal angka (apabila dari query berupa num/int/double)
    final String totalDisplay = trx['total'] is String
        ? trx['total']
        : _formatRupiah(trx['total_amount']);

    // 2. Normalisasi Tampilan Status Tag
    String statusLabel = 'Lunas';
    Color tagBgColor = colorScheme.primaryContainer;
    Color tagTextColor = colorScheme.onPrimaryContainer;

    if (rawStatus == 'completed' || rawStatus == 'lunas') {
      statusLabel = 'Lunas';
      tagBgColor = colorScheme.primaryContainer;
      tagTextColor = colorScheme.onPrimaryContainer;
    } else if (rawStatus == 'voided' ||
        rawStatus == 'void' ||
        rawStatus == 'cancelled') {
      statusLabel = 'Void';
      tagBgColor = colorScheme.errorContainer;
      tagTextColor = colorScheme.onErrorContainer;
    } else {
      statusLabel = rawStatus;
      tagBgColor = colorScheme.outlineVariant;
      tagTextColor = colorScheme.onSurfaceVariant;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  invoice, // Sdh di-cast .toString()
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  "$timeOnly - $desc",
                  style: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    fontSize: 13,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                totalDisplay,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: tagBgColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: tagTextColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
