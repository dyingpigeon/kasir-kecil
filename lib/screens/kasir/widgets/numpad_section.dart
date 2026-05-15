import 'package:flutter/material.dart';

class NumpadSection extends StatelessWidget {
  final Function(String) onKeyTap;

  const NumpadSection({super.key, required this.onKeyTap});

  @override
  Widget build(BuildContext context) {
    final buttons = [
      '7', '8', '9', 'del',
      '4', '5', '6', '000',
      '1', '2', '3', '00',
      '0', '.', '', 'check', // Note: Saya tambahkan string kosong '' agar posisinya pas di grid bawah jika diperlukan, atau sesuaikan dengan desain aslimu.
    ];

    // Jika kamu ingin tombol check ada di ujung kanan bawah memakan 2 space,
    // grid layout aslimu sudah cukup oke. Saya asumsikan array-nya sama persis dengan punyamu.
    final List<String> originalButtons = [
      '7', '8', '9', 'del',
      '4', '5', '6', '000',
      '1', '2', '3', '00',
      '0', '.', 'check', 
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1.3,
      ),
      itemCount: originalButtons.length,
      itemBuilder: (context, index) {
        return NumpadButton(label: originalButtons[index], onTap: onKeyTap);
      },
    );
  }
}

// --- WIDGET TOMBOL MANDIRI UNTUK OPTIMASI PERFORMA ---
class NumpadButton extends StatefulWidget {
  final String label;
  final Function(String) onTap;

  const NumpadButton({super.key, required this.label, required this.onTap});

  @override
  State<NumpadButton> createState() => _NumpadButtonState();
}

class _NumpadButtonState extends State<NumpadButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    // 🔴 AMBIL TEMA AKTIF DARI CONTEXT
    final colorScheme = Theme.of(context).colorScheme;

    // 1. Tentukan Warna Dasar Menggunakan Tema
    // Default: Menggunakan warna 'surface' (putih di light mode, biru gelap di dark mode)
    Color bgColor = colorScheme.surface; 
    
    // Default teks: Menggunakan warna kontras di atas surface (onSurface)
    Color textColor = colorScheme.onSurface;

    Widget content = Text(
      widget.label,
      style: TextStyle(
        color: textColor, // Menggunakan warna dinamis
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
    );

    // Override warna untuk tombol khusus
    if (widget.label == 'del') {
      bgColor = colorScheme.error; // Mengambil warna merah dari tema
      content = Icon(Icons.backspace_outlined, color: colorScheme.onError); 
    } else if (widget.label == 'check') {
      bgColor = colorScheme.primary; // Mengambil warna Teal/Turquoise dari tema
      content = Icon(Icons.check, color: colorScheme.onPrimary);
    } else if (widget.label == '00' || widget.label == '000') {
      bgColor = colorScheme.secondary; // Mengambil warna sekunder agar sedikit berbeda dengan tombol angka
      // Teks untuk tombol sekunder menyesuaikan kontrasnya
      content = Text(
        widget.label,
        style: TextStyle(
          color: colorScheme.onSecondary, 
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      );
    }

    // 2. Gunakan GestureDetector
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      onTap: () => widget.onTap(widget.label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 60),
        decoration: BoxDecoration(
          color: _isPressed ? bgColor.withOpacity(0.7) : bgColor,
          borderRadius: BorderRadius.circular(8),
          boxShadow: _isPressed
              ? []
              : [
                  BoxShadow(
                    // Shadow diatur opacity-nya agar tidak terlalu pekat di Light Mode
                    color: colorScheme.shadow.withOpacity(0.1), 
                    offset: const Offset(0, 2),
                    blurRadius: 2,
                  ),
                ],
        ),
        child: Center(child: content),
      ),
    );
  }
}