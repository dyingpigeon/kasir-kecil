import 'package:flutter/material.dart';

class CategoryTabsSection extends StatefulWidget {
  const CategoryTabsSection({super.key});

  @override
  State<CategoryTabsSection> createState() => _CategoryTabsSectionState();
}

class _CategoryTabsSectionState extends State<CategoryTabsSection> {
  final List<String> categories = [
    "Semua",
    "Stok Rendah",
    "Jasa",
    "Benda",
    "Kebutuhan",
  ];
  int selectedIndex = 0; // Default yang aktif adalah "Semua"

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 30,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final isSelected = index == selectedIndex;

          return GestureDetector(
            onTap: () => setState(() => selectedIndex = index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
              decoration: BoxDecoration(
                // Jika aktif pakai warna primer, jika tidak pakai warna surface/kartu
                color: isSelected ? colorScheme.primary : colorScheme.surface,
                borderRadius: BorderRadius.circular(20), // Kapsul membulat
                border: Border.all(
                  color: isSelected
                      ? colorScheme.primary
                      : colorScheme.outline.withOpacity(0.3),
                ),
              ),
              child: Center(
                child: Text(
                  categories[index],
                  style: TextStyle(
                    fontSize: 14,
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
