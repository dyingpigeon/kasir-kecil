import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kasir_kecil/widgets/card.dart'; // Impor base card bawaan proyek Anda

class ProductCardItem extends StatefulWidget {
  final String name;
  final String barcode;
  final String unit;
  final int stock;
  final String price;
  final IconData iconData;
  final Color iconColor;
  final int cartQty;
  final VoidCallback onAddTap;
  final VoidCallback onRemoveTap;
  final ValueChanged<int> onQtyTap;

  const ProductCardItem({
    super.key,
    required this.name,
    required this.barcode,
    required this.unit,
    required this.stock,
    required this.price,
    required this.iconData,
    required this.iconColor,
    required this.cartQty,
    required this.onAddTap,
    required this.onRemoveTap,
    required this.onQtyTap,
  });

  @override
  State<ProductCardItem> createState() => _ProductCardItemState();
}

class _ProductCardItemState extends State<ProductCardItem> {
  late TextEditingController _qtyController;

  // Flag untuk mencegah loop: saat user sedang mengetik, jangan override dari luar
  bool _isUserEditing = false;

  @override
  void initState() {
    super.initState();
    _qtyController = TextEditingController(
      text: widget.cartQty > 0 ? '${widget.cartQty}' : '0',
    );
  }

  @override
  void didUpdateWidget(ProductCardItem oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Sinkronkan teks hanya jika:
    // 1. Nilai cartQty berubah dari luar (misal: tombol + atau -)
    // 2. User TIDAK sedang aktif mengetik di field ini
    if (oldWidget.cartQty != widget.cartQty && !_isUserEditing) {
      final newText = widget.cartQty > 0 ? '${widget.cartQty}' : '0';
      if (_qtyController.text != newText) {
        _qtyController.text = newText;
        // Tempatkan kursor di akhir teks
        _qtyController.selection = TextSelection.collapsed(
          offset: newText.length,
        );
      }
    }
  }

  @override
  void dispose() {
    _qtyController.dispose();
    super.dispose();
  }

  String _fmt(num angka) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(angka);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bool hasQty = widget.cartQty > 0;

    return BaseProductCard(
      title: widget.name,
      subtitle: "${widget.price} · ${widget.stock} · ${widget.unit}",
      leadingIcon: widget.iconData,
      leadingIconColor: widget.iconColor,
      onTap: widget.onAddTap,
      showShadow: true,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                // 1. Tombol Minus (-)
                InkWell(
                  onTap: () {
                    // Pastikan flag editing dimatikan saat user tekan tombol fisik
                    _isUserEditing = false;
                    widget.onRemoveTap();
                  },
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Icon(
                      Icons.remove,
                      size: 14,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),

                // 2. Kotak Tengah — TextField Inline dengan controller persisten
                Container(
                  constraints: const BoxConstraints(minWidth: 32),
                  width: 36,
                  height: 28,
                  alignment: Alignment.center,
                  child: TextField(
                    controller: _qtyController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    cursorColor: colorScheme.primary,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: hasQty
                          ? colorScheme.primary
                          : colorScheme.onSurface,
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      isDense: true,
                    ),
                    onTap: () {
                      // Saat field diketuk, pilih semua teks supaya mudah dihapus & diketik ulang
                      _qtyController.selection = TextSelection(
                        baseOffset: 0,
                        extentOffset: _qtyController.text.length,
                      );
                    },
                    onChanged: (value) {
                      // Tandai bahwa user sedang aktif mengetik
                      // agar didUpdateWidget tidak menimpa input
                      _isUserEditing = true;

                      if (value.isEmpty) {
                        // Field dikosongkan — emit 0 tapi jangan langsung hapus dari keranjang
                        // biarkan user selesai mengetik angka berikutnya
                        return;
                      }

                      final int? angkaBaru = int.tryParse(value);
                      if (angkaBaru != null) {
                        widget.onQtyTap(angkaBaru);
                      }
                    },
                    onEditingComplete: () {
                      // User selesai mengetik (tekan enter / tutup keyboard)
                      _isUserEditing = false;

                      final String currentText = _qtyController.text;
                      if (currentText.isEmpty || currentText == '0') {
                        // Jika dikosongkan lalu selesai — emit 0 untuk hapus dari keranjang
                        widget.onQtyTap(0);
                        _qtyController.text = '0';
                      }

                      FocusScope.of(context).unfocus();
                    },
                    onTapOutside: (_) {
                      // User tap di luar field — anggap selesai mengetik
                      _isUserEditing = false;

                      final String currentText = _qtyController.text;
                      if (currentText.isEmpty || currentText == '0') {
                        widget.onQtyTap(0);
                        _qtyController.text = '0';
                      }

                      FocusScope.of(context).unfocus();
                    },
                  ),
                ),

                // 3. Tombol Plus (+)
                InkWell(
                  onTap: () {
                    // Pastikan flag editing dimatikan saat user tekan tombol fisik
                    _isUserEditing = false;
                    widget.onAddTap();
                  },
                  borderRadius: const BorderRadius.horizontal(
                    right: Radius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Icon(
                      Icons.add,
                      size: 14,
                      color: colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
