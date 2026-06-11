import 'package:flutter/material.dart';

class StickyCheckoutBar extends StatelessWidget {
  final int totalItem;
  final double totalBelanja;
  final VoidCallback onBayarTap;
  final VoidCallback onDeleteTap;
  final VoidCallback?
  onRingkasanTap; // nullable karena di mode kalkulator tidak butuh

  const StickyCheckoutBar({
    super.key,
    required this.totalItem,
    required this.totalBelanja,
    required this.onBayarTap,
    required this.onDeleteTap,
    this.onRingkasanTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            offset: const Offset(0, -4),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          InkWell(
            onTap: onRingkasanTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      "Total ($totalItem Item)",
                      style: TextStyle(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 10,
                      ),
                    ),
                    if (onRingkasanTap != null) ...[
                      const SizedBox(width: 4),
                      Icon(
                        Icons.keyboard_arrow_up,
                        size: 16,
                        color: colorScheme.primary,
                      ),
                    ],
                  ],
                ),
                Text(
                  "Rp $totalBelanja",
                  style: TextStyle(
                    color: colorScheme.primary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 14),
          IconButton(onPressed: onDeleteTap, icon: Icon(Icons.delete)),
          ElevatedButton(
            onPressed: onBayarTap,
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              "BAYAR",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
