import 'package:flutter/material.dart';
import 'package:kasir_kecil/screens/audit/audit_list_screen.dart';

// ==========================================
// TOMBOL AKSI (WA, CSV, AUDIT)
// ==========================================
class LaporanActionButtons extends StatelessWidget {
  final bool showAudit;
  final VoidCallback? onWaPressed;
  final VoidCallback? onCsvPressed;
  final VoidCallback? onAuditPressed;

  const LaporanActionButtons({
    super.key,
    this.showAudit = false,
    this.onWaPressed,
    this.onCsvPressed,
    this.onAuditPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: _buildBtn(
            colorScheme,
            "WA",
            onPressed:
                onWaPressed ??
                () {
                  // Default: Tampilkan snackbar info
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Fitur share WA coming soon')),
                  );
                },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildBtn(
            colorScheme,
            "CSV",
            onPressed:
                onCsvPressed ??
                () {
                  // Default: Tampilkan snackbar info
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Fitur export CSV coming soon'),
                    ),
                  );
                },
          ),
        ),
        if (showAudit) ...[
          const SizedBox(width: 12),
          Expanded(
            child: _buildBtn(
              colorScheme,
              "Audit",
              onPressed:
                  onAuditPressed ??
                  () {
                    // Default: Navigate ke AuditListScreen
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AuditListScreen(),
                      ),
                    );
                  },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBtn(
    ColorScheme colorScheme,
    String label, {
    required VoidCallback onPressed,
  }) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 14),
        side: BorderSide(color: colorScheme.outline.withOpacity(0.4), width: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: colorScheme.surface,
      ),
      child: Text(
        label,
        style: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
