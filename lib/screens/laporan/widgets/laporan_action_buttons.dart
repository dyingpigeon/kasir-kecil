import 'package:flutter/material.dart';

// ==========================================
// TOMBOL AKSI (WA, CSV, AUDIT)
// ==========================================
class LaporanActionButtons extends StatelessWidget {
  final bool showAudit;
  const LaporanActionButtons({super.key, this.showAudit = false});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(child: _buildBtn(colorScheme, "WA")),
        const SizedBox(width: 12),
        Expanded(child: _buildBtn(colorScheme, "CSV")),
        if (showAudit) ...[
          const SizedBox(width: 12),
          Expanded(child: _buildBtn(colorScheme, "Audit")),
        ],
      ],
    );
  }

  Widget _buildBtn(ColorScheme colorScheme, String label) {
    return OutlinedButton(
      onPressed: () {},
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 14),
        // 💡 Border side disesuaikan dengan outline/outlineVariant dari theme
        side: BorderSide(color: colorScheme.outline.withOpacity(0.4), width: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: colorScheme.surface,
      ),
      child: Text(
        label,
        style: TextStyle(
          // 💡 Teks tombol disesuaikan dengan warna permukaan surface
          color: colorScheme.onSurface, 
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}