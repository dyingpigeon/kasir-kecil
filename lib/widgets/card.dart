import 'package:flutter/material.dart';

class BaseProductCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? subSubtitle;

  final IconData? leadingIcon;
  final Color? leadingIconColor;

  final Widget?
  trailing; // 🔴 Pengganti 'price', 'showChevron', 'showAddButton'
  final Widget? footer;

  final VoidCallback? onTap;

  const BaseProductCard({
    super.key,
    required this.title,
    this.subtitle,
    this.subSubtitle,
    this.leadingIcon,
    this.leadingIconColor,
    this.trailing,
    this.footer,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colorScheme.outline.withOpacity(0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                // ==========================================
                // KIRI: LEADING ICON (Opsional)
                // ==========================================
                if (leadingIcon != null) ...[
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: (leadingIconColor ?? colorScheme.primary)
                          .withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      leadingIcon,
                      color: leadingIconColor ?? colorScheme.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                ],

                // ==========================================
                // TENGAH: TITLE, SUBTITLE, SUB-SUBTITLE
                // ==========================================
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. TITLE Utama
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      // 2. SUBTITLE (Misal: Barcode, atau Kategori)
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: TextStyle(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                      ],

                      // 3. SUB-SUBTITLE (Misal: Informasi Stok)
                      if (subSubtitle != null && subSubtitle!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subSubtitle!,
                          style: TextStyle(
                            color: colorScheme.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // ==========================================
                // KANAN: TRAILING WIDGET (Sangat Fleksibel)
                // ==========================================
                if (trailing != null) ...[const SizedBox(width: 12), trailing!],
              ],
            ),

            // ==========================================
            // BAWAH: FOOTER (Opsional)
            // ==========================================
            if (footer != null) ...[const SizedBox(height: 12), footer!],
          ],
        ),
      ),
    );
  }
}
