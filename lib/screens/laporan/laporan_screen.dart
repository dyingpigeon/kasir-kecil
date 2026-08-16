// lib/screens/laporan/laporan_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kasir_kecil/controllers/laporan_controller.dart';
import 'package:kasir_kecil/utils/laporan_exporter.dart';
import 'package:kasir_kecil/screens/audit/audit_list_screen.dart';
import 'package:kasir_kecil/screens/laporan/views/harian_laporan_view.dart';
import 'package:kasir_kecil/screens/laporan/views/bulanan_laporan_view.dart';
import 'package:kasir_kecil/screens/laporan/views/tahunan_laporan_view.dart';
import 'package:kasir_kecil/screens/laporan/views/shift_laporan_view.dart';
import 'package:kasir_kecil/widgets/header.dart';
import 'package:kasir_kecil/controllers/session_controller.dart';
import 'package:kasir_kecil/screens/session/tutup_hari_sheet.dart';

// ── Enum tab mode lokal ──────────────────────────────────────────────────────
enum _TabMode { shift, harian, bulanan, tahunan }

// =============================================================================
// LAPORAN SCREEN (Shell)
// =============================================================================

class LaporanScreen extends StatelessWidget {
  const LaporanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // ShiftController dihapus — state shift kini ada di dalam LaporanController.
    return const _LaporanScreenBody();
  }
}

// =============================================================================
// BODY
// =============================================================================

class _LaporanScreenBody extends StatefulWidget {
  const _LaporanScreenBody();

  @override
  State<_LaporanScreenBody> createState() => _LaporanScreenBodyState();
}

class _LaporanScreenBodyState extends State<_LaporanScreenBody> {
  bool _isShiftMode = false;

  // ── Tab aktif ──────────────────────────────────────────────────────────────
  _TabMode get _tabModeAktif {
    if (_isShiftMode) return _TabMode.shift;
    final controller = context.read<LaporanController>();
    if (controller.activePeriod.isBulanan) return _TabMode.bulanan;
    if (controller.activePeriod.isTahunan) return _TabMode.tahunan;
    return _TabMode.harian;
  }

  // ── Loading / Error ────────────────────────────────────────────────────────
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

  // ── Pickers ────────────────────────────────────────────────────────────────
  Future<void> _pickDaily(
    BuildContext context,
    LaporanController controller,
  ) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: controller.activePeriod.dari,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      helpText: 'Pilih Tanggal Laporan',
    );
    if (picked != null) controller.setHarianSpesifik(picked);
  }

  // Future<void> _pickShift(
  //   BuildContext context,
  //   LaporanController controller,
  // ) async {
  //   DateTime initialDate = DateTime.now();
  //   if (controller.sesiAktif != null) {
  //     final t = DateTime.tryParse(
  //       controller.sesiAktif!['opened_at']?.toString() ?? '',
  //     );
  //     if (t != null) initialDate = t;
  //   }

  //   final picked = await showDatePicker(
  //     context: context,
  //     initialDate: initialDate,
  //     firstDate: DateTime(2020),
  //     lastDate: DateTime.now(),
  //     helpText: 'Pilih Tanggal Shift',
  //   );
  //   if (picked == null) return;

  //   final targetDate = DateTime(picked.year, picked.month, picked.day);
  //   Map<String, dynamic>? targetSesi;

  //   for (final sesi in controller.daftarSesi) {
  //     final openedAt = DateTime.tryParse(sesi['opened_at']?.toString() ?? '');
  //     if (openedAt != null) {
  //       final sesiDate = DateTime(openedAt.year, openedAt.month, openedAt.day);
  //       if (sesiDate == targetDate) {
  //         targetSesi = sesi;
  //         break;
  //       }
  //     }
  //   }

  //   if (targetSesi != null) {
  //     await controller.pilihSesi((targetSesi['id'] as num).toInt());
  //   } else if (context.mounted) {
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       const SnackBar(content: Text('Tidak ada shift di tanggal tersebut')),
  //     );
  //   }
  // }

  void _pickShift(BuildContext context, LaporanController controller) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.6,
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Pilih Shift',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                itemCount: controller.daftarSesi.length,
                itemBuilder: (context, index) {
                  final sesi = controller.daftarSesi[index];
                  final sessionId = (sesi['id'] as num).toInt();
                  final isSelected = sessionId == controller.sesiAktifId;
                  final label = controller.labelUntukSesi(sesi);

                  return ListTile(
                    leading: Icon(
                      isSelected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: isSelected
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.outlineVariant,
                      size: 20,
                    ),
                    title: Text(
                      label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      controller.pilihSesi(sessionId);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickMonth(
    BuildContext context,
    LaporanController controller,
  ) async {
    int tempYear = controller.activePeriod.dari.year;
    final pickedMonth = await showDialog<int>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            final now = DateTime.now();
            final months = [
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
            return AlertDialog(
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => setState(() => tempYear--),
                  ),
                  Text(
                    '$tempYear',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed: tempYear < now.year
                        ? () => setState(() => tempYear++)
                        : null,
                  ),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: GridView.builder(
                  shrinkWrap: true,
                  itemCount: 12,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 1.5,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemBuilder: (context, index) {
                    final isFuture =
                        tempYear == now.year && (index + 1) > now.month;
                    return InkWell(
                      onTap: isFuture
                          ? null
                          : () => Navigator.pop(ctx, index + 1),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isFuture
                              ? Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest
                                    .withValues(alpha: 0.3)
                              : Theme.of(
                                  context,
                                ).colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          months[index],
                          style: TextStyle(
                            color: isFuture
                                ? Theme.of(context).disabledColor
                                : Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        );
      },
    );
    if (pickedMonth != null) {
      controller.setBulananSpesifik(tempYear, pickedMonth);
    }
  }

  Future<void> _pickYear(
    BuildContext context,
    LaporanController controller,
  ) async {
    final currentYear = controller.activePeriod.dari.year;
    final picked = await showDialog<int>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text(
            'Pilih Tahun Laporan',
            style: TextStyle(fontSize: 16),
          ),
          content: SizedBox(
            width: 300,
            height: 300,
            child: YearPicker(
              firstDate: DateTime(2020),
              lastDate: DateTime.now(),
              selectedDate: DateTime(currentYear),
              onChanged: (DateTime dateTime) {
                Navigator.pop(ctx, dateTime.year);
              },
            ),
          ),
        );
      },
    );
    if (picked != null) controller.setTahunanSpesifik(picked);
  }

  // ── Tutup Buku Bulanan ─────────────────────────────────────────────────────
  Future<void> _showTutupBukuDialog(
    BuildContext context,
    LaporanController controller,
  ) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Konfirmasi Tutup Buku'),
          content: Text(
            'Apakah Anda yakin ingin mengunci dan menutup buku periode '
            '${controller.activePeriod.labelDisplay}? '
            'Data yang sudah ditutup tidak akan berubah meskipun ada '
            'transaksi yang dihapus di kemudian hari.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Theme.of(context).colorScheme.onError,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Ya, Tutup Buku'),
            ),
          ],
        );
      },
    );

    if (confirm == true && context.mounted) {
      _showLoading(context);
      final success = await controller.eksekusiTutupBuku();
      if (context.mounted) {
        Navigator.pop(context);
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Tutup buku berhasil! Data telah diarsipkan.'),
            ),
          );
        } else {
          _showError(
            context,
            'Gagal melakukan tutup buku. Pastikan audit sudah selesai.',
          );
        }
      }
    }
  }

  // ── Tutup Hari ─────────────────────────────────────────────────────────────
  Future<void> _showTutupHariSheet(BuildContext context) async {
    final berhasil = await showTutupHariSheet(context);

    if (berhasil && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Hari ini berhasil ditutup! Sampai jumpa besok 👋'),
          backgroundColor: Colors.green,
        ),
      );
      // Refresh keduanya — periodik dan shift — dari satu controller
      final controller = context.read<LaporanController>();
      controller.refreshDataAktif();
      controller.refreshShiftDataAktif();
    }
  }

  // ── Export Handlers ────────────────────────────────────────────────────────
  Future<void> _handlePdfExport(
    BuildContext context,
    LaporanController controller,
  ) async {
    _showLoading(context);
    try {
      final metadata = await controller.getExportMetadata();
      final fullTransaksi = await controller.getFullTransaksiForExport();
      final lossLogs = await controller.getLossLogsForExport();
      final correctionLogs = await controller.getCorrectionLogsForExport();
      final voidLogs = await controller.getVoidLogsForExport();

      final file = await LaporanExporter.generatePDF(
        judul: 'Laporan Keuangan - ${metadata['periode']}',
        metadata: metadata,
        ringkasan: controller.ringkasan,
        transaksiList: fullTransaksi,
        lossLogs: lossLogs,
        correctionLogs: correctionLogs,
        voidLogs: voidLogs,
      );

      if (context.mounted) Navigator.pop(context);
      await LaporanExporter.shareFile(file);
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        _showError(context, 'Gagal mengekspor PDF: $e');
      }
    }
  }

  Future<void> _handleXlsxExport(
    BuildContext context,
    LaporanController controller,
  ) async {
    _showLoading(context);
    try {
      final metadata = await controller.getExportMetadata();
      final fullTransaksi = await controller.getFullTransaksiForExport();
      final flatTransaksi = await controller.getFlatTransaksiForCsv();
      final lossLogs = await controller.getLossLogsForExport();
      final auditSessions = await controller.getAuditSessionsForExport();
      final correctionLogs = await controller.getCorrectionLogsForExport();
      final voidLogs = await controller.getVoidLogsForExport();

      final file = await LaporanExporter.generateXLSX(
        metadata: metadata,
        ringkasan: controller.ringkasan,
        transaksiList: fullTransaksi,
        flatTransaksiList: flatTransaksi,
        lossLogs: lossLogs,
        auditSessions: auditSessions,
        correctionLogs: correctionLogs,
        voidLogs: voidLogs,
      );

      if (context.mounted) Navigator.pop(context);
      await LaporanExporter.shareFile(file);
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        _showError(context, 'Gagal mengekspor XLSX: $e');
      }
    }
  }

  Future<void> _handleCsvExport(
    BuildContext context,
    LaporanController controller,
  ) async {
    _showLoading(context);
    try {
      final flatTransaksi = await controller.getFlatTransaksiForCsv();
      final file = await LaporanExporter.generateCSV(flatTransaksi);

      if (context.mounted) Navigator.pop(context);
      await LaporanExporter.shareFile(file);
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        _showError(context, 'Gagal mengekspor CSV: $e');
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

  // =============================================================================
  // BUILD
  // =============================================================================

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<LaporanController>();
    final session = context.watch<SessionController>();

    // ── Computed tutup hari ──────────────────────────────────────────────────
    final canTutupHari =
        session.isKasirAktif &&
        (controller.activePeriod.isHarian || _isShiftMode);

    final isSudahDitutup =
        !session.isKasirAktif &&
        session.status == StatusSesi.belumAdaSesi &&
        (controller.activePeriod.isHarian || _isShiftMode);

    final headerSubtitle = _isShiftMode
        ? controller.labelSesi
        : controller.activePeriod.labelDisplay;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ───────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 8.0,
              ),
              child: CustomHeader(
                title: 'Laporan',
                subtitle: headerSubtitle,
                indicators: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {
                      if (_isShiftMode) {
                        _pickShift(context, controller);
                      } else if (controller.activePeriod.isBulanan) {
                        _pickMonth(context, controller);
                      } else if (controller.activePeriod.isTahunan) {
                        _pickYear(context, controller);
                      } else {
                        _pickDaily(context, controller);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Theme.of(
                            context,
                          ).colorScheme.primary.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _isShiftMode
                                ? Icons.access_time_outlined
                                : Icons.calendar_month,
                            size: 14,
                            color: Theme.of(
                              context,
                            ).colorScheme.onPrimaryContainer,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            headerSubtitle,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(
                                context,
                              ).colorScheme.onPrimaryContainer,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.keyboard_arrow_down,
                            size: 16,
                            color: Theme.of(
                              context,
                            ).colorScheme.onPrimaryContainer,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                actionButton: IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: () {
                    if (_isShiftMode) {
                      controller.refreshShiftDataAktif();
                    } else {
                      controller.refreshDataAktif();
                    }
                  },
                ),
              ),
            ),

            // ── Tab Switcher ──────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 4.0,
              ),
              child: SegmentedButton<_TabMode>(
                segments: const [
                  ButtonSegment(
                    value: _TabMode.shift,
                    label: Text('Shift', style: TextStyle(fontSize: 10.5)),
                    icon: Icon(Icons.access_time_outlined, size: 14),
                  ),
                  ButtonSegment(
                    value: _TabMode.harian,
                    label: Text('Harian', style: TextStyle(fontSize: 10.5)),
                    icon: Icon(Icons.today, size: 14),
                  ),
                  ButtonSegment(
                    value: _TabMode.bulanan,
                    label: Text('Bulanan', style: TextStyle(fontSize: 10.5)),
                    icon: Icon(Icons.calendar_view_month, size: 14),
                  ),
                  ButtonSegment(
                    value: _TabMode.tahunan,
                    label: Text('Tahunan', style: TextStyle(fontSize: 10.5)),
                    icon: Icon(Icons.calendar_today, size: 14),
                  ),
                ],
                selected: {_tabModeAktif},
                onSelectionChanged: (Set<_TabMode> newSelection) {
                  final tab = newSelection.first;
                  if (tab == _TabMode.shift) {
                    setState(() => _isShiftMode = true);
                    // Inisialisasi data shift jika belum pernah dimuat
                    if (!controller.hasSesi) {
                      controller.loadShiftDataInit();
                    }
                  } else {
                    setState(() => _isShiftMode = false);
                    controller.setPeriod(
                      tab == _TabMode.bulanan
                          ? PeriodFilter.bulanan
                          : tab == _TabMode.tahunan
                          ? PeriodFilter.tahunan
                          : PeriodFilter.hariIni,
                    );
                  }
                },
                style: const ButtonStyle(
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
            const SizedBox(height: 8),

            // ── Konten Utama ──────────────────────────────────────────────────
            Expanded(
              child: _isShiftMode
                  // ── Tab Shift ──────────────────────────────────────────────
                  ? (controller.isShiftLoading
                        ? const Center(child: CircularProgressIndicator())
                        : !controller.hasSesi
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.history_toggle_off_outlined,
                                    size: 48,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Belum ada sesi tercatat.',
                                    style: TextStyle(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: controller.refreshShiftDataAktif,
                            child: SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(16.0),
                              child: ShiftDashboardView(
                                // ── Data dari LaporanController ──
                                labelSesi: controller.labelSesi,
                                ringkasan: controller.shiftRingkasan,
                                transaksiList: controller.shiftTransaksiList,
                                topProdukList: controller.shiftTopProdukList,
                                peakHoursData: controller.shiftPeakHoursData,
                                isSesiOpen: controller.isSesiOpen,
                                isSesiClosed: controller.isSesiClosed,
                                modalAwalKas: controller.shiftModalAwalKas,
                                ekspektasiKas: controller.shiftEkspektasiKas,
                                kasFisikAkhir: controller.shiftKasFisikAkhir,
                                selisihKas: controller.shiftSelisihKas,
                                catatanSelisih: controller.shiftCatatanSelisih,
                                catatanHari: controller.shiftCatatanHari,
                                adaSesiSebelumnya: controller.adaSesiSebelumnya,
                                adaSesiSesudahnya: controller.adaSesiSesudahnya,
                                onSesiSebelumnya: controller.sesiSebelumnya,
                                onSesiSesudahnya: controller.sesiSesudahnya,
                                daftarSesi: controller.daftarSesi,
                                sesiAktifId: controller.sesiAktifId,
                                labelUntukSesi: controller.labelUntukSesi,
                                onPilihSesi: controller.pilihSesi,
                                // ── Tutup shift ──
                                canTutupHari: canTutupHari,
                                isSudahDitutup: isSudahDitutup,
                                onTutupHari: () => _showTutupHariSheet(context),
                                // ── Export ──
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
                          ))
                  // ── Tab Harian / Bulanan / Tahunan ─────────────────────────
                  : (controller.isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : RefreshIndicator(
                            onRefresh: controller.refreshDataAktif,
                            child: SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(16.0),
                              child: controller.activePeriod.isBulanan
                                  ? MonthlyLaporanView(
                                      dateLabel: controller.isPeriodClosed
                                          ? '${controller.activePeriod.labelDisplay} (Arsip)'
                                          : controller
                                                .activePeriod
                                                .labelDisplay,
                                      ringkasan: controller.ringkasan,
                                      topProducts: controller.topProdukList,
                                      dailySummaries: controller.dailySummaries,
                                      canTutupBuku: controller.canTutupBuku,
                                      isPeriodClosed: controller.isPeriodClosed,
                                      onPrevMonth: () =>
                                          controller.navigasiBulan(-1),
                                      onNextMonth: () =>
                                          controller.navigasiBulan(1),
                                      onTutupBuku: () => _showTutupBukuDialog(
                                        context,
                                        controller,
                                      ),
                                      onPdfPressed: () =>
                                          _handlePdfExport(context, controller),
                                      onWaPressed: () =>
                                          _handleWaExport(context, controller),
                                      onCsvPressed: () =>
                                          _handleCsvExport(context, controller),
                                      onXlsxPressed: () => _handleXlsxExport(
                                        context,
                                        controller,
                                      ),
                                    )
                                  : controller.activePeriod.isTahunan
                                  ? YearlyLaporanView(
                                      dateLabel:
                                          controller.activePeriod.labelDisplay,
                                      ringkasan: controller.ringkasan,
                                      topProducts: controller.topProdukList,
                                      monthlySummaries:
                                          controller.monthlySummaries,
                                      onPrevYear: () =>
                                          controller.navigasiTahun(-1),
                                      onNextYear: () =>
                                          controller.navigasiTahun(1),
                                      onPdfPressed: () =>
                                          _handlePdfExport(context, controller),
                                      onWaPressed: () =>
                                          _handleWaExport(context, controller),
                                      onCsvPressed: () =>
                                          _handleCsvExport(context, controller),
                                      onXlsxPressed: () => _handleXlsxExport(
                                        context,
                                        controller,
                                      ),
                                    )
                                  : DailyDashboardView(
                                      dateLabel:
                                          controller.activePeriod.labelDisplay,
                                      ringkasan: controller.ringkasan,
                                      transactions: controller.transaksiList,
                                      topProdukList: controller.topProdukList,
                                      peakHoursData: controller.peakHoursData,
                                      lowStockProducts:
                                          controller.lowStockProducts,
                                      onPdfPressed: () =>
                                          _handlePdfExport(context, controller),
                                      onWaPressed: () =>
                                          _handleWaExport(context, controller),
                                      onCsvPressed: () =>
                                          _handleCsvExport(context, controller),
                                      onXlsxPressed: () => _handleXlsxExport(
                                        context,
                                        controller,
                                      ),
                                      onAuditPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const AuditListScreen(),
                                          ),
                                        );
                                      },
                                    ),
                            ),
                          )),
            ),
          ],
        ),
      ),
    );
  }
}
