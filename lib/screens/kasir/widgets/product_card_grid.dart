import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Card kotak untuk grid 2-kolom di layar kasir.
///
/// State qty dikelola dari luar (controller) — widget ini stateless.
/// Tiga kondisi visual:
///   • qty == 0  → hanya tombol [+]
///   • qty > 0   → muncul [−] · [angka] · [+], border hijau, badge qty
///   • stok == 0 → greyed-out, tombol [+] disabled (jasa selalu stok 999)
class ProductCardGrid extends StatelessWidget {
  final String name;
  final String unit;
  final int stock; // Gunakan 999 untuk jasa (tidak terbatas)
  final double price;
  final bool isService;
  final int qty; // Jumlah di keranjang, dari controller

  final VoidCallback onAdd;
  final VoidCallback onRemove;
  final ValueChanged<int> onSetQty; // Dipanggil saat user edit angka manual

  const ProductCardGrid({
    super.key,
    required this.name,
    required this.unit,
    required this.stock,
    required this.price,
    required this.isService,
    required this.qty,
    required this.onAdd,
    required this.onRemove,
    required this.onSetQty,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isOutOfStock = stock <= 0;
    final inCart = qty > 0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: inCart
              ? cs.primary.withOpacity(0.6)
              : cs.outline.withOpacity(0.2),
          width: inCart ? 1.5 : 0.5,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: isOutOfStock ? null : onAdd,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Baris atas: ikon + badge qty ──
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Ikon produk
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: isService
                            ? cs.primaryContainer.withOpacity(0.5)
                            : cs.secondaryContainer.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        isService
                            ? Icons.design_services_outlined
                            : Icons.inventory_2_outlined,
                        size: 16,
                        color: isService ? cs.primary : cs.secondary,
                      ),
                    ),

                    const Spacer(),

                    // Badge qty (hanya muncul kalau ada di keranjang)
                    if (inCart)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: cs.primary,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '$qty',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: cs.onPrimary,
                          ),
                        ),
                      ),

                    // Badge "Habis" (hanya kalau stok 0)
                    if (isOutOfStock)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: cs.errorContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Habis',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: cs.onErrorContainer,
                          ),
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 8),

                // ── Nama produk ──
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),

                const SizedBox(height: 2),

                // ── Stok ──
                Text(
                  isService ? 'Jasa' : 'Stok: $stock $unit',
                  style: TextStyle(
                    fontSize: 11,
                    color: isOutOfStock
                        ? cs.error
                        : cs.onSurfaceVariant.withOpacity(0.7),
                  ),
                ),

                const Spacer(),

                // ── Harga ──
                Text(
                  _fmtHarga(price),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                ),

                const SizedBox(height: 8),

                // ── Kontrol qty ──
                _buildQtyControl(context, cs, isOutOfStock),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQtyControl(
    BuildContext context,
    ColorScheme cs,
    bool isOutOfStock,
  ) {
    if (!inCart(qty)) {
      // Belum di keranjang → hanya tombol +
      return SizedBox(
        width: double.infinity,
        height: 30,
        child: _QtyButton(
          icon: Icons.add,
          color: isOutOfStock ? cs.outline.withOpacity(0.3) : cs.primary,
          iconColor: isOutOfStock
              ? cs.onSurface.withOpacity(0.3)
              : cs.onPrimary,
          onTap: isOutOfStock ? null : onAdd,
          filled: true,
        ),
      );
    }

    // Sudah di keranjang → [−] [angka] [+]
    return SizedBox(
      height: 30,
      child: Row(
        children: [
          // Tombol −
          _QtyButton(
            icon: Icons.remove,
            color: cs.surfaceVariant,
            iconColor: cs.onSurfaceVariant,
            onTap: onRemove,
            filled: false,
          ),

          // Input angka — bisa di-tap untuk edit manual
          Expanded(
            child: GestureDetector(
              onTap: () => _showQtyDialog(context),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: cs.primary.withOpacity(0.5)),
                  borderRadius: BorderRadius.circular(6),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$qty',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: cs.primary,
                  ),
                ),
              ),
            ),
          ),

          // Tombol +
          _QtyButton(
            icon: Icons.add,
            color: cs.primary,
            iconColor: cs.onPrimary,
            onTap: onAdd,
            filled: true,
          ),
        ],
      ),
    );
  }

  // Dialog input qty manual saat angka di-tap
  void _showQtyDialog(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ctrl = TextEditingController(text: '$qty');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(name, style: const TextStyle(fontSize: 14)),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Jumlah',
            suffix: Text(unit, style: TextStyle(color: cs.onSurfaceVariant)),
            border: const OutlineInputBorder(),
            isDense: true,
          ),
          onSubmitted: (_) {
            _applyQty(ctrl.text);
            Navigator.pop(ctx);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              _applyQty(ctrl.text);
              Navigator.pop(ctx);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _applyQty(String raw) {
    final n = int.tryParse(raw) ?? 0;
    onSetQty(n < 0 ? 0 : n);
  }

  bool inCart(int q) => q > 0;

  String _fmtHarga(double p) {
    // Format: Rp 3.500 (titik ribuan, tanpa desimal)
    final s = p.toInt().toString();
    final buf = StringBuffer('Rp ');
    int rem = s.length % 3;
    if (rem > 0) buf.write(s.substring(0, rem));
    for (int i = rem; i < s.length; i += 3) {
      if (i > 0) buf.write('.');
      buf.write(s.substring(i, i + 3));
    }
    return buf.toString();
  }
}

// ── Tombol kecil − / + ──────────────────────────────────────────────────────
class _QtyButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color iconColor;
  final VoidCallback? onTap;
  final bool filled;

  const _QtyButton({
    required this.icon,
    required this.color,
    required this.iconColor,
    required this.onTap,
    required this.filled,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: filled ? color : color,
          borderRadius: BorderRadius.circular(6),
          border: filled ? null : Border.all(color: color),
        ),
        child: Icon(icon, size: 16, color: iconColor),
      ),
    );
  }
}
