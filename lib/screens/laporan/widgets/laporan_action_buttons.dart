import 'package:flutter/material.dart';
import 'package:kasir_kecil/screens/audit/audit_list_screen.dart';

// ==========================================
// TOMBOL AKSI: SHARE (2/3) + AUDIT (1/3)
// ==========================================
class LaporanActionButtons extends StatelessWidget {
  final bool showAudit;
  final VoidCallback? onPdfPressed;
  final VoidCallback? onWaPressed;
  final VoidCallback? onCsvPressed;
  final VoidCallback? onXlsxPressed;
  final VoidCallback? onAuditPressed;

  const LaporanActionButtons({
    super.key,
    this.showAudit = true,
    this.onPdfPressed,
    this.onWaPressed,
    this.onCsvPressed,
    this.onXlsxPressed,
    this.onAuditPressed,
  });

  void _tampilkanPilihanShare(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    showModalBottomSheet(
      context: context,
      backgroundColor: colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Bagikan Laporan',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 20),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 2.5,
                children: [
                  _buildShareOption(
                    context,
                    icon: Icons.picture_as_pdf,
                    label: 'PDF',
                    onTap: () {
                      Navigator.pop(ctx);
                      if (onPdfPressed != null) {
                        onPdfPressed!();
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Fitur PDF coming soon'),
                          ),
                        );
                      }
                    },
                  ),
                  _buildShareOption(
                    context,
                    icon: Icons.chat,
                    label: 'Teks WA',
                    onTap: () {
                      Navigator.pop(ctx);
                      if (onWaPressed != null) {
                        onWaPressed!();
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Fitur Teks WA coming soon'),
                          ),
                        );
                      }
                    },
                  ),
                  _buildShareOption(
                    context,
                    icon: Icons.table_chart,
                    label: 'CSV',
                    onTap: () {
                      Navigator.pop(ctx);
                      if (onCsvPressed != null) {
                        onCsvPressed!();
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Fitur CSV coming soon'),
                          ),
                        );
                      }
                    },
                  ),
                  _buildShareOption(
                    context,
                    icon: Icons.grid_on,
                    label: 'XLSX',
                    onTap: () {
                      Navigator.pop(ctx);
                      if (onXlsxPressed != null) {
                        onXlsxPressed!();
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Fitur XLSX coming soon'),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Widget _buildShareOption(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
          // border: Border.all(
          //   color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          // ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            Icon(icon, size: 22, color: colorScheme.primary),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (!showAudit) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: colorScheme.primary.withValues(alpha: 0.2),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => _tampilkanPilihanShare(context),
            icon: const Icon(Icons.share),
            label: const Text('Bagikan'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              backgroundColor: colorScheme.primary,
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: colorScheme.primary.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: FilledButton.icon(
              onPressed: () => _tampilkanPilihanShare(context),
              icon: const Icon(Icons.share),
              label: const Text('Bagikan'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                backgroundColor: colorScheme.primary,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 1,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: OutlinedButton.icon(
              onPressed:
                  onAuditPressed ??
                  () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AuditListScreen(),
                      ),
                    );
                  },
              icon: const Icon(Icons.assignment),
              label: const Text('Audit'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                backgroundColor: colorScheme.surface,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
