import 'package:flutter/material.dart';

class CategoryTabsSection extends StatelessWidget {
  final List<String> categories; // 💡 Menerima daftar nama kategori dari luar
  final String
  selectedCategory; // 💡 Menerima kategori mana yang sedang aktif saat ini
  final ValueChanged<String>
  onTabSelected; // 💡 Callback ketika tab ditekan agar Screen tahu

  const CategoryTabsSection({
    super.key,
    required this.categories,
    required this.selectedCategory,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      height:
          32, // Dinaikkan sedikit ke 32 agar teks ukuran 14 tidak sesak vertikal
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final categoryName = categories[index];
          // 💡 Penentu aktif atau tidak diubah dari indeks ke pencocokan nilai string-nya
          final isSelected = categoryName == selectedCategory;

          return GestureDetector(
            onTap: () => onTabSelected(
              categoryName,
            ), // 💡 Teriakkan perubahan ke parent screen
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: isSelected ? colorScheme.primary : colorScheme.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? colorScheme.primary
                      // 💡 Menggunakan withValues (alpha) pengganti withOpacity
                      : colorScheme.outline.withValues(alpha: 0.2),
                ),
                // 💡 SHADOW ELEVATED (0.05 / 5% Alpha)
                boxShadow: [
                  BoxShadow(
                    color: isSelected
                        ? colorScheme.primary.withValues(
                            alpha: 0.25,
                          ) // Shadow berwarna saat aktif
                        : Colors.black.withValues(
                            alpha: 0.05,
                          ), // Shadow pudar 5% saat tidak aktif
                    blurRadius: isSelected ? 6 : 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  categoryName,
                  style: TextStyle(
                    fontSize:
                        13, // 13-14 adalah ukuran ideal untuk kapsul kategori ringkas
                    color: isSelected
                        ? colorScheme.onPrimary
                        : colorScheme.onSurfaceVariant,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                    ),
                  ),
              ),
            ),
          );
        },
      ),
    );
  }
}
