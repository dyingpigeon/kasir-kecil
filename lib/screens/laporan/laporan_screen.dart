// lib/screens/laporan/laporan_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kasir_kecil/controllers/laporan_controller.dart';
import 'package:kasir_kecil/utils/laporan_exporter.dart';
import 'package:kasir_kecil/screens/audit/audit_list_screen.dart';
import 'package:kasir_kecil/screens/laporan/views/harian_laporan_view.dart'; // Path ke DailyLaporanView Anda
import 'package:kasir_kecil/widgets/header.dart';

class LaporanScreen extends StatelessWidget {
  const LaporanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // 💡 ChangeNotifierProvider Lokal:
    // Controller hanya hidup selama LaporanScreen terbuka & otomatis dispose saat ditutup.
    return ChangeNotifierProvider(
      create: (_) => LaporanController()..loadDataInit(),
      child: const _LaporanScreenBody(),
    );
  }
}

class _LaporanScreenBody extends StatelessWidget {
  const _LaporanScreenBody();

  // --- REUSABLE DIALOG & NOTIFICATION ---
  void _showLoading(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
  }

  void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );
  }

  // --- EXPORT HANDLERS ---
  Future<void> _handlePdfExport(
    BuildContext context,
    LaporanController controller,
  ) async {
    _showLoading(context);
    try {
      final fullTransaksi = await controller.getFullTransaksiForExport();
      final judulDinamis =
          'Laporan Keuangan - ${controller.activePeriod.labelDisplay}';

      final file = await LaporanExporter.generatePDF(
        judul: judulDinamis,
        ringkasan: controller.ringkasan,
        transaksiList: fullTransaksi,
      );

      if (context.mounted) Navigator.pop(context); // Tutup loading
      await LaporanExporter.shareFile(file);
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        _showError(context, 'Gagal mengekspor PDF: $e');
      }
    }
  }

  Future<void> _handleCsvExport(
    BuildContext context,
    LaporanController controller,
  ) async {
    _showLoading(context);
    try {
      final fullTransaksi = await controller.getFullTransaksiForExport();
      final file = await LaporanExporter.generateCSV(fullTransaksi);

      if (context.mounted) Navigator.pop(context);
      await LaporanExporter.shareFile(file);
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        _showError(context, 'Gagal mengekspor CSV: $e');
      }
    }
  }

  Future<void> _handleXlsxExport(
    BuildContext context,
    LaporanController controller,
  ) async {
    _showLoading(context);
    try {
      final fullTransaksi = await controller.getFullTransaksiForExport();
      final file = await LaporanExporter.generateXLSX(fullTransaksi);

      if (context.mounted) Navigator.pop(context);
      await LaporanExporter.shareFile(file);
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        _showError(context, 'Gagal mengekspor XLSX: $e');
      }
    }
  }

  Future<void> _handleWaExport(
    BuildContext context,
    LaporanController controller,
  ) async {
    try {
      final pesan = controller.generateWaDetail();
      await LaporanExporter.shareViaWhatsApp(pesan);
    } catch (e) {
      if (context.mounted) {
        _showError(context, 'Gagal membuka WhatsApp: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<LaporanController>();

    return Scaffold(
      // ❌ HAPUS appBar, karena kita akan pakai CustomHeader di body
      body: SafeArea(
        // opsional, agar aman dari notch/status bar
        child: Column(
          children: [
            // ✅ Header laporan yang benar, langsung di dalam body
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 8.0,
              ),
              child: CustomHeader(
                title: "Laporan",
                subtitle: controller.activePeriod.labelDisplay,
                // 🟢 Slot indikator (misal ikon kalender + label periode)
                indicators: Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: 16,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      controller.activePeriod.labelDisplay,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                // Tombol aksi (refresh)
                actionButton: IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: () => controller.refreshDataAktif(),
                ),
                // customButton bisa dipakai untuk tombol lain (misal filter)
              ),
            ),

            // Isi utama laporan
            Expanded(
              child: controller.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: () => controller.refreshDataAktif(),
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(16.0),
                        child: DailyLaporanView(
                          dateLabel: controller.activePeriod.labelDisplay,
                          ringkasan: controller.ringkasan,
                          transactions: controller.transaksiList,
                          onPdfPressed: () =>
                              _handlePdfExport(context, controller),
                          onWaPressed: () =>
                              _handleWaExport(context, controller),
                          onCsvPressed: () =>
                              _handleCsvExport(context, controller),
                          onXlsxPressed: () =>
                              _handleXlsxExport(context, controller),
                          onAuditPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AuditListScreen(),
                              ),
                            );
                          },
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
