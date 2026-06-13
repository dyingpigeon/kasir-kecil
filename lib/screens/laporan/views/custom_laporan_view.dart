import 'package:flutter/material.dart';
import '../widgets/metric_card.dart';

class CustomLaporanView extends StatelessWidget {
  final bool isResultView;
  final Map<String, dynamic> ringkasan;
  final DateTime? dari;
  final DateTime? sampai;
  final Function(DateTime) onSelectDari;
  final Function(DateTime) onSelectSampai;
  final VoidCallback onReset;

  const CustomLaporanView({
    super.key,
    required this.isResultView,
    required this.ringkasan,
    this.dari,
    this.sampai,
    required this.onSelectDari,
    required this.onSelectSampai,
    required this.onReset,
  });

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
    return isResultView
        ? _buildCustomResultView(context)
        : _buildCustomPickerView(context);
  }

  // ==========================================
  // 1. FASE MEMILIH TANGGAL (PICKER)
  // ==========================================
  Widget _buildCustomPickerView(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2030),
                  );
                  if (picked != null) onSelectDari(picked);
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "DARI TANGGAL",
                        style: TextStyle(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _fmtDate(dari),
                        style: TextStyle(
                          color: colorScheme.onSurface,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: InkWell(
                onTap: dari == null
                    ? null
                    : () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: dari!,
                          firstDate: dari!,
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) onSelectSampai(picked);
                      },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: dari == null
                        ? colorScheme.surfaceContainer
                        : colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "SAMPAI TANGGAL",
                        style: TextStyle(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _fmtDate(sampai),
                        style: TextStyle(
                          color: dari == null
                              ? colorScheme.onSurfaceVariant
                              : colorScheme.onSurface,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Center(
          child: Text(
            "Silakan ketuk kotak di atas untuk memilih rentang tanggal pencarian laporan.",
            textAlign: TextAlign
                .center, // 💡 PERBAIKAN: Diubah dari CenterTextAlign.center ke TextAlign.center
            style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 11),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // 2. FASE HASIL SELEKSI (RESULT)
  // ==========================================
  Widget _buildCustomResultView(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final omzet = (ringkasan['total_revenue'] as num?)?.toDouble() ?? 0.0;
    final labaBersih = (ringkasan['net_profit'] as num?)?.toDouble() ?? 0.0;
    final margin = omzet > 0 ? (labaBersih / omzet) * 100 : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: MetricCard(
                title: "Omzet Custom",
                value: _fmt(omzet),
                subtitle: "Rentang terpilih",
                subtitleColor: colorScheme.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MetricCard(
                title: "Laba Bersih",
                value: _fmt(labaBersih),
                subtitle: "margin ${margin.toStringAsFixed(1)}%",
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: onReset,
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
        Center(
          child: Text(
            "Hasil analisis khusus periode ${_fmtDate(dari)} s/d ${_fmtDate(sampai)}",
            style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 11),
          ),
        ),
      ],
    );
  }
}
