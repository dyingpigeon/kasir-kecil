// import 'package:flutter/material.dart';

// class BaseProductCard extends StatelessWidget {
//   final String title;
//   final String? subtitle;
//   final String? subSubtitle;

//   final IconData? leadingIcon;
//   final Color? leadingIconColor;

//   final Widget? trailing;
//   final Widget? footer;

//   final VoidCallback? onTap;

//   const BaseProductCard({
//     super.key,
//     required this.title,
//     this.subtitle,
//     this.subSubtitle,
//     this.leadingIcon,
//     this.leadingIconColor,
//     this.trailing,
//     this.footer,
//     this.onTap,
//   });

//   @override
//   Widget build(BuildContext context) {
//     final colorScheme = Theme.of(context).colorScheme;

//     return InkWell(
//       onTap: onTap,
//       borderRadius: BorderRadius.circular(16),
//       child: Container(
//         padding: const EdgeInsets.all(12),
//         decoration: BoxDecoration(
//           color: colorScheme.surface,
//           borderRadius: BorderRadius.circular(16),
//           boxShadow: [
//             BoxShadow(
//               color: Colors.black.withValues(alpha: 0.1), // Sangat halus
//               blurRadius: 10, // Memudar dengan lembut
//               offset: const Offset(0, 4),
//             ),
//           ],
//           // border: Border.all(color: colorScheme.outline.withOpacity(0.2)),
//         ),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.stretch,
//           children: [
//             Row(
//               children: [
//                 // ==========================================
//                 // KIRI: LEADING ICON (Opsional)
//                 // ==========================================
//                 if (leadingIcon != null) ...[
//                   Container(
//                     padding: const EdgeInsets.all(8),
//                     decoration: BoxDecoration(
//                       color: (leadingIconColor ?? colorScheme.primary)
//                           .withOpacity(0.2),
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                     child: Icon(
//                       leadingIcon,
//                       color: leadingIconColor ?? colorScheme.primary,
//                       size: 20,
//                     ),
//                   ),
//                   const SizedBox(width: 12),
//                 ],

//                 // ==========================================
//                 // TENGAH: TITLE, SUBTITLE, SUB-SUBTITLE
//                 // ==========================================
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       // 1. TITLE Utama
//                       Text(
//                         title,
//                         style: const TextStyle(
//                           fontSize: 14,
//                           fontWeight: FontWeight.bold,
//                         ),
//                       ),

//                       // 2. SUBTITLE (Misal: Barcode, atau Kategori)
//                       if (subtitle != null && subtitle!.isNotEmpty) ...[
//                         const SizedBox(height: 2),
//                         Text(
//                           subtitle!,
//                           style: TextStyle(
//                             color: colorScheme.onSurfaceVariant,
//                             fontSize: 12,
//                           ),
//                         ),
//                       ],

//                       // 3. SUB-SUBTITLE (Misal: Informasi Stok)
//                       if (subSubtitle != null && subSubtitle!.isNotEmpty) ...[
//                         const SizedBox(height: 2),
//                         Text(
//                           subSubtitle!,
//                           style: TextStyle(
//                             color: colorScheme.primary,
//                             fontSize: 12,
//                             fontWeight: FontWeight.w600,
//                           ),
//                         ),
//                       ],
//                     ],
//                   ),
//                 ),

//                 // ==========================================
//                 // KANAN: TRAILING WIDGET (Sangat Fleksibel)
//                 // ==========================================
//                 if (trailing != null) ...[const SizedBox(width: 12), trailing!],
//               ],
//             ),

//             // ==========================================
//             // BAWAH: FOOTER (Opsional)
//             // ==========================================
//             if (footer != null) ...[const SizedBox(height: 12), footer!],
//           ],
//         ),
//       ),
//     );
//   }
// }

// lib/widgets/base_product_card.dart

import 'package:flutter/material.dart';

/// Card dasar yang fleksibel untuk seluruh aplikasi Kasir Kecil.
///
/// Mendukung dua mode:
///   1. Mode Row klasik: [leadingIcon] + title/subtitle/subSubtitle + [trailing]
///   2. Mode konten bebas: gunakan [content] untuk mengisi seluruh body card.
///
/// [footer] selalu tampil di bawah row/content jika disediakan.
class BaseProductCard extends StatelessWidget {
  // ── Mode Row (klasik) ──
  final String? title;
  final String? subtitle;
  final String? subSubtitle;
  final IconData? leadingIcon;
  final Color? leadingIconColor;
  final Widget? trailing;

  // ── Mode Konten Bebas ──
  final Widget? content;

  // ── Bersama ──
  final Widget? footer;
  final VoidCallback? onTap;

  /// Radius sudut card. Default 12 (flat, sesuai gaya notifikasi).
  final double borderRadius;

  /// Padding dalam card. Default semua sisi 16.
  final EdgeInsetsGeometry padding;

  final bool showShadow;

  const BaseProductCard({
    super.key,
    // Mode row
    this.title,
    this.subtitle,
    this.subSubtitle,
    this.leadingIcon,
    this.leadingIconColor,
    this.trailing,
    // Mode bebas
    this.content,
    // Bersama
    this.footer,
    this.onTap,
    this.borderRadius = 12,
    this.padding = const EdgeInsets.all(16),
    this.showShadow = false,
  }) : assert(
         title != null || content != null,
         'Harus ada title (mode row) atau content (mode bebas)',
       );

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    Widget body;

    if (content != null) {
      // ── Mode konten bebas ──
      body = content!;
    } else {
      // ── Mode row klasik ──
      body = Row(
        children: [
          if (leadingIcon != null) ...[
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: (leadingIconColor ?? colorScheme.primary).withOpacity(
                  0.12,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                leadingIcon,
                color: leadingIconColor ?? colorScheme.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title!,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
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
          if (trailing != null) ...[const SizedBox(width: 12), trailing!],
        ],
      );
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow:
              showShadow // ← kondisional
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            body,
            if (footer != null) ...[const SizedBox(height: 12), footer!],
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// WIDGET TURUNAN — bisa langsung pakai, atau jadikan referensi
// ══════════════════════════════════════════════════════════════════════════════

/// Card dengan Switch di kanan. Cocok untuk toggle notifikasi, fitur on/off.
class SwitchCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  const SwitchCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return BaseProductCard(
      title: title,
      subtitle: subtitle,
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeThumbColor: colorScheme.primary,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    );
  }
}

/// Card dengan header icon+label dan body widget bebas di bawahnya.
/// Cocok untuk threshold input, time picker, dll.
class InputCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String description;
  final Widget child;

  const InputCard({
    super.key,
    required this.icon,
    required this.label,
    required this.description,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return BaseProductCard(
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: colorScheme.onSurfaceVariant),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: TextStyle(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
