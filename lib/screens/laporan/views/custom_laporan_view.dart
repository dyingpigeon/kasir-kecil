import 'package:flutter/material.dart';
import '../widgets/metric_card.dart';
import '../widgets/bar_chart_widget.dart';
import '../widgets/laporan_action_buttons.dart';

class CustomLaporanView extends StatefulWidget {
  final bool isResultView;
  final Map<String, dynamic> ringkasan;
  final DateTime? dari;
  final DateTime? sampai;
  final Function(DateTime) onSelectDari;
  final Function(DateTime) onSelectSampai;
  final VoidCallback onReset;
  final VoidCallback onLihatLaporan; // <-- baru: tombol "Lihat laporan"
  final List<Map<String, dynamic>> chartData; // <-- data untuk grafik harian

  const CustomLaporanView({
    super.key,
    required this.isResultView,
    required this.ringkasan,
    this.dari,
    this.sampai,
    required this.onSelectDari,
    required this.onSelectSampai,
    required this.onReset,
    required this.onLihatLaporan,
    this.chartData = const [],
  });

  @override
  State<CustomLaporanView> createState() => _CustomLaporanViewState();
}

class _CustomLaporanViewState extends State<CustomLaporanView> {
  // Untuk navigasi bulan di kalender (tampilan visual)
  late DateTime _currentMonth;

  @override
  void initState() {
    super.initState();
    _currentMonth = widget.dari ?? DateTime.now();
  }

  void _goToPrevMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1);
    });
  }

  void _goToNextMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1);
    });
  }

  String _fmtDate(DateTime? d) {
    if (d == null) return "-";
    return "${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}";
  }

  String _fmt(double angka) {
    if (angka >= 1000000)
      return 'Rp ${(angka / 1000000).toStringAsFixed(1)} jt';
    if (angka >= 1000) return 'Rp ${(angka / 1000).toStringAsFixed(0)} rb';
    return 'Rp ${angka.toStringAsFixed(0)}';
  }

  @override
  Widget build(BuildContext context) {
    return widget.isResultView
        ? _buildCustomResultView(context)
        : _buildCustomPickerView(context);
  }

  // ════════════════════════════════════════════════════════
  // 1. PICKER VIEW – memilih rentang tanggal
  // ════════════════════════════════════════════════════════
  Widget _buildCustomPickerView(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Row: Dari / Sampai ──
        Row(
          children: [
            Expanded(
              child: _buildDateBox(
                label: "DARI TANGGAL",
                date: widget.dari,
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: widget.dari ?? DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2030),
                  );
                  if (picked != null) widget.onSelectDari(picked);
                },
                colorScheme: colorScheme,
                isActive: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildDateBox(
                label: "SAMPAI TANGGAL",
                date: widget.sampai,
                onTap: widget.dari == null
                    ? null
                    : () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: widget.dari!,
                          firstDate: widget.dari!,
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) widget.onSelectSampai(picked);
                      },
                colorScheme: colorScheme,
                isActive: widget.dari != null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // ── Kalender Bulan ──
        _buildCalendar(colorScheme),

        const SizedBox(height: 20),

        // ── Tombol "Lihat laporan" ──
        ElevatedButton(
          onPressed: (widget.dari != null && widget.sampai != null)
              ? widget.onLihatLaporan
              : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: colorScheme.primary,
            foregroundColor: colorScheme.onPrimary,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            elevation: 0,
          ),
          child: const Text(
            "Lihat laporan",
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 12),

        // ── Tombol Reset ──
        OutlinedButton(
          onPressed: widget.onReset,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12),
            side: BorderSide(color: colorScheme.outlineVariant),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: Text(
            "Reset",
            style: TextStyle(
              color: colorScheme.onSurface,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDateBox({
    required String label,
    required DateTime? date,
    required VoidCallback? onTap,
    required ColorScheme colorScheme,
    required bool isActive,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isActive
              ? colorScheme.surfaceContainerHigh
              : colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isActive
                ? colorScheme.outlineVariant
                : colorScheme.outlineVariant.withOpacity(0.3),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _fmtDate(date),
              style: TextStyle(
                color: isActive
                    ? colorScheme.onSurface
                    : colorScheme.onSurfaceVariant.withOpacity(0.5),
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Kalender sederhana (visual + navigasi bulan) ──
  Widget _buildCalendar(ColorScheme colorScheme) {
    final daysInMonth = _getDaysInMonth(_currentMonth);
    final firstDayOfMonth = DateTime(
      _currentMonth.year,
      _currentMonth.month,
      1,
    );
    final startOffset = firstDayOfMonth.weekday % 7; // 0 = Minggu, 6 = Sabtu

    // Tentukan apakah tanggal tertentu berada dalam rentang yang dipilih
    bool isInRange(DateTime day) {
      if (widget.dari == null || widget.sampai == null) return false;
      return day.isAfter(widget.dari!.subtract(const Duration(days: 1))) &&
          day.isBefore(widget.sampai!.add(const Duration(days: 1)));
    }

    bool isStart(DateTime day) {
      return widget.dari != null &&
          day.year == widget.dari!.year &&
          day.month == widget.dari!.month &&
          day.day == widget.dari!.day;
    }

    bool isEnd(DateTime day) {
      return widget.sampai != null &&
          day.year == widget.sampai!.year &&
          day.month == widget.sampai!.month &&
          day.day == widget.sampai!.day;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          // ── Header bulan + panah ──
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: Icon(
                  Icons.chevron_left,
                  color: colorScheme.onSurfaceVariant,
                ),
                onPressed: _goToPrevMonth,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              Text(
                "${_monthName(_currentMonth.month)} ${_currentMonth.year}",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                  fontSize: 14,
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.chevron_right,
                  color: colorScheme.onSurfaceVariant,
                ),
                onPressed: _goToNextMonth,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // ── Grid hari ──
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: 4,
              mainAxisSpacing: 4,
              childAspectRatio: 1.1,
            ),
            itemCount: 42,
            itemBuilder: (ctx, index) {
              final dayNumber = index - startOffset + 1;
              if (dayNumber < 1 || dayNumber > daysInMonth) {
                return const SizedBox.shrink();
              }
              final date = DateTime(
                _currentMonth.year,
                _currentMonth.month,
                dayNumber,
              );
              final inRange = isInRange(date);
              final isStartDate = isStart(date);
              final isEndDate = isEnd(date);
              final isToday =
                  date.year == DateTime.now().year &&
                  date.month == DateTime.now().month &&
                  date.day == DateTime.now().day;

              Color? bgColor;
              Color? textColor = colorScheme.onSurface;
              if (inRange) {
                bgColor = colorScheme.primaryContainer.withOpacity(0.3);
              }
              if (isStartDate || isEndDate) {
                bgColor = colorScheme.primary;
                textColor = colorScheme.onPrimary;
              }

              return Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  dayNumber.toString(),
                  style: TextStyle(
                    color: textColor,
                    fontWeight: isStartDate || isEndDate
                        ? FontWeight.bold
                        : FontWeight.normal,
                    fontSize: 13,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  int _getDaysInMonth(DateTime date) {
    return DateTime(date.year, date.month + 1, 0).day;
  }

  String _monthName(int month) {
    const names = [
      "Januari",
      "Februari",
      "Maret",
      "April",
      "Mei",
      "Juni",
      "Juli",
      "Agustus",
      "September",
      "Oktober",
      "November",
      "Desember",
    ];
    return names[month - 1];
  }

  // ════════════════════════════════════════════════════════
  // 2. RESULT VIEW – menampilkan hasil laporan
  // ════════════════════════════════════════════════════════
  Widget _buildCustomResultView(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final omzet =
        (widget.ringkasan['total_revenue'] as num?)?.toDouble() ?? 0.0;
    final totalTx =
        (widget.ringkasan['total_transactions'] as num?)?.toInt() ?? 0;
    final labaBersih =
        (widget.ringkasan['net_profit'] as num?)?.toDouble() ?? 0.0;
    final margin = omzet > 0 ? (labaBersih / omzet) * 100 : 0.0;

    // Siapkan data untuk grafik (label tanggal & tinggi batang)
    final List<String> chartLabels = widget.chartData
        .map((e) => e['date'].toString())
        .toList();
    final List<int> chartHeights = widget.chartData.map((e) {
      final val = double.tryParse(e['omzet'].toString()) ?? 0.0;
      return (val / 10000).clamp(1, 10).toInt();
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Header rentang ──
        Text(
          "Laporan Custom",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          "${_fmtDate(widget.dari)} – ${_fmtDate(widget.sampai)}",
          style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 16),

        // ── Metric: Omzet & Transaksi ──
        Row(
          children: [
            Expanded(
              child: MetricCard(
                title: "Omzet",
                value: _fmt(omzet),
                subtitle: "Rentang terpilih",
                subtitleColor: colorScheme.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MetricCard(
                title: "Transaksi",
                value: "$totalTx",
                subtitle: "margin ${margin.toStringAsFixed(1)}%",
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // ── Grafik Omzet per Hari ──
        if (widget.chartData.isNotEmpty)
          BarChartWidget(
            title: "OMZET PER HARI",
            labels: chartLabels,
            heights: chartHeights,
            showLegend: false,
            barWidth: 24,
          ),
        const SizedBox(height: 16),

        // ── Tombol Ekspor (WA, CSV) ──
        // LaporanActionButtons(
        //   showAudit: false,
        //   onWaPressed: () {
        //     // TODO: implementasi WA
        //     ScaffoldMessenger.of(context).showSnackBar(
        //       const SnackBar(content: Text('Fitur WA coming soon')),
        //     );
        //   },
        //   onCsvPressed: () {
        //     // TODO: implementasi CSV
        //     ScaffoldMessenger.of(context).showSnackBar(
        //       const SnackBar(content: Text('Fitur CSV coming soon')),
        //     );
        //   },
        //   // Sembunyikan tombol PDF/XLSX atau bisa ditambahkan
        // ),
        const SizedBox(height: 12),

        // ── Tombol Ubah Rentang ──
        OutlinedButton(
          onPressed: widget.onReset,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12),
            side: BorderSide(color: colorScheme.outlineVariant),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: Text(
            "Ubah Rentang Tanggal",
            style: TextStyle(
              color: colorScheme.onSurface,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 12),

        // ── Aksi tambahan: Detail transaksi & Catat kehilangan ──
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  // TODO: navigasi ke Detail Transaksi dengan filter tanggal
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Detail transaksi coming soon'),
                    ),
                  );
                },
                icon: const Icon(Icons.receipt_long, size: 18),
                label: const Text("Detail transaksi"),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  side: BorderSide(color: colorScheme.outlineVariant),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  // TODO: navigasi ke Catat Kehilangan
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Catat kehilangan coming soon'),
                    ),
                  );
                },
                icon: const Icon(Icons.warning_amber, size: 18),
                label: const Text("Catat kehilangan"),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  side: BorderSide(color: colorScheme.outlineVariant),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
