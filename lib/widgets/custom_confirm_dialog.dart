import 'package:flutter/material.dart';

class CustomConfirmDialog extends StatelessWidget {
  final String title;
  final String content;
  final String confirmText;
  final VoidCallback onConfirm;
  final Color? confirmColor;

  const CustomConfirmDialog({
    super.key,
    required this.title,
    required this.content,
    this.confirmText = "Ya, Lanjutkan",
    required this.onConfirm,
    this.confirmColor,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AlertDialog(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      content: Text(content),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      actions: [
        // Tombol Batal (Standar)
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Batal"),
        ),
        // Tombol Konfirmasi (Customizable)
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: confirmColor ?? colorScheme.primary,
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            onConfirm(); // Jalankan aksi yang dikirim
            Navigator.pop(context); // Tutup dialog
          },
          child: Text(confirmText),
        ),
      ],
    );
  }
}
