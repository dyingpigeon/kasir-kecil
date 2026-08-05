import 'package:flutter/material.dart';
import '../widgets/financial_details_card.dart';
import '../widgets/laporan_action_buttons.dart';
import '../widgets/metric_card.dart';
import '../widgets/transaction_card.dart';
import '../riwayat_transaksi_screen.dart';

class DailyLaporanView extends StatelessWidget {
  final String dateLabel;
  final Map<String, dynamic> ringkasan;
  final List<Map<String, dynamic>> transactions;

  // 💡 Menambahkan callback parameter untuk diteruskan ke LaporanActionButtons
  final VoidCallback onPdfPressed;
  final VoidCallback onWaPressed;
  final VoidCallback onCsvPressed;
  final VoidCallback onXlsxPressed;
  final VoidCallback onAuditPressed;

  const DailyLaporanView({
    super.key,
    required this.dateLabel,
    required this.ringkasan,
    required this.transactions,
    required this.onPdfPressed,
    required this.onWaPressed,
    required this.onCsvPressed,
    required this.onXlsxPressed,
    required this.onAuditPressed,
  });

  // Helper Format Rupiah Internal
  String _fmt(double angka) {
    if (angka >= 1000000)
      return 'Rp ${(angka / 1000000).toStringAsFixed(1)} jt';
    if (angka >= 1000) return 'Rp ${(angka / 1000).toStringAsFixed(0)} rb';
    return 'Rp ${angka.toStringAsFixed(0)}';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // EKSTRAK DATA DARI CONTROLLER
    final omzet = (ringkasan['total_revenue'] as num?)?.toDouble() ?? 0.0;
    final labaBersih = (ringkasan['net_profit'] as num?)?.toDouble() ?? 0.0;
    final hpp = (ringkasan['total_hpp'] as num?)?.toDouble() ?? 0.0;
    final labaKotor = (ringkasan['gross_profit'] as num?)?.toDouble() ?? 0.0;
    final bebanRugi = (ringkasan['total_loss'] as num?)?.toDouble() ?? 0.0;
    final totalTrx = (ringkasan['total_transactions'] as num?)?.toInt() ?? 0;

    final margin = omzet > 0 ? (labaBersih / omzet) * 100 : 0.0;
    final avgTrx = totalTrx > 0 ? omzet / totalTrx : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(
            dateLabel, // Menampilkan tanggal riil!
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: MetricCard(
                title: "Omzet",
                value: _fmt(omzet),
                subtitle: "Riil hari ini",
                subtitleColor: colorScheme.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MetricCard(
                title: "Laba bersih",
                value: _fmt(labaBersih),
                subtitle: "margin ${margin.toStringAsFixed(1)}%",
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: MetricCard(
                title: "Transaksi",
                value: "$totalTrx",
                subtitle: "avg ${_fmt(avgTrx)}",
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: MetricCard(
                title: "Item terjual",
                value: "-", // Placeholder sementara (belum dihitung di query)
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Memasukkan data riil ke kartu rincian keuangan
        FinancialDetailsCard(
          omzet: _fmt(omzet),
          hpp: _fmt(hpp),
          labaKotor: _fmt(labaKotor),
          beban: _fmt(bebanRugi),
          labaBersih: _fmt(labaBersih),
        ),

        const SizedBox(height: 16),

        // 💡 Memasukkan callback ke dumb widget LaporanActionButtons
        LaporanActionButtons(
          showAudit: true,
          onPdfPressed: onPdfPressed,
          onWaPressed: onWaPressed,
          onCsvPressed: onCsvPressed,
          onXlsxPressed: onXlsxPressed,
          onAuditPressed: onAuditPressed,
        ),

        const SizedBox(height: 24),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "TRANSAKSI TERBARU",
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const RiwayatTransaksiScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.chevron_right, size: 18),
              label: const Text("Lihat Semua"),
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
            ),
          ],
        ),

        const SizedBox(height: 8),
        if (transactions.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Text(
                "Belum ada transaksi.",
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
            ),
          ),

        // Menampilkan 5 transaksi terakhir saja agar tidak terlalu panjang
        ...transactions.take(5).map((trx) {
          // Amankan data agar tidak crash jika invoice_number atau field lain dibaca sebagai int
          final safeTrx = Map<String, dynamic>.from(trx);
          safeTrx['invoice_number'] = trx['invoice_number']?.toString() ?? '-';

          return TransactionCard(trx: safeTrx);
        }),
      ],
    );
  }
}
