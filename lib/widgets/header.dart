import 'package:flutter/material.dart';

class CustomHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? actionButton;
  final Widget? customButton;
  
  // 🔴 SLOT BARU: Bebas diisi widget apa saja (termasuk Row berisi banyak icon)
  final Widget? indicators; 

  const CustomHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.actionButton,
    this.customButton,
    this.indicators, 
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: colorScheme.onSurface,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),

        // ── SLOT UNTUK INDIKATOR (Bebas diisi apa saja) ──
        if (indicators != null) ...[
          indicators!,
          
          // Pembatas otomatis jika ada tombol lain di sebelahnya
          if (actionButton != null || customButton != null)
            Container(
              height: 24,
              width: 1,
              margin: const EdgeInsets.symmetric(horizontal: 8),
              color: colorScheme.outlineVariant,
            ),
        ],

        // ── SLOT TOMBOL BAWAAN ──
        if (actionButton != null) actionButton!,
        if (customButton != null) ...[
          const SizedBox(width: 8),
          customButton!
        ],
      ],
    );
  }
}