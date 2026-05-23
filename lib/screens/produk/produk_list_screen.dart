import 'package:flutter/material.dart';
import 'package:kasir_kecil/widgets/header.dart'; // Pastikan path ini benar
import 'widgets/search_bar_section.dart';
import 'widgets/category_tabs_section.dart';
import 'widgets/product_card_item.dart';

class ProdukListScreen extends StatelessWidget {
  const ProdukListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Data Dummy untuk dicoba
    final List<Map<String, dynamic>> dummyProducts = [
      {
        "name": "Indomie Goreng",
        "barcode": "8999999045055",
        "unit": "pcs",
        "stock": 48,
        "price": "Rp 3.500",
        "icon": Icons.ramen_dining,
        "color": Colors.redAccent,
      },
      {
        "name": "Aqua 600ml",
        "barcode": "8993560151074",
        "unit": "pcs",
        "stock": 4,
        "price": "Rp 4.000",
        "icon": Icons.water_drop,
        "color": Colors.blueAccent,
      },
      {
        "name": "Beras 1kg",
        "barcode": "8999999112233",
        "unit": "kg",
        "stock": 0,
        "price": "Rp 15.000",
        "icon": Icons.rice_bowl,
        "color": Colors.pinkAccent,
      },
      {
        "name": "Pulpen Pilot G-1",
        "barcode": "8997123456789",
        "unit": "pcs",
        "stock": 30,
        "price": "Rp 7.000",
        "icon": Icons.edit,
        "color": Colors.blueGrey,
      },
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // 1. Header
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 8.0,
              ),
              child: CustomHeader(
                title: "Produk",
                subtitle: "248 produk tersedia",
                actionButton: IconButton(
                  onPressed: () {
                    // Aksi tambah produk baru
                  },
                  icon: const Icon(Icons.add),
                ),
              ),
            ),

            // 2. Search Bar
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: SearchBarSection(),
            ),

            const SizedBox(height: 16),

            // 3. Category Tabs
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: CategoryTabsSection(),
            ),

            const SizedBox(height: 16),

            // 4. Product List
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 8.0,
                ),
                itemCount: dummyProducts.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final item = dummyProducts[index];
                  return ProductCardItem(
                    name: item['name'],
                    barcode: item['barcode'],
                    unit: item['unit'],
                    stock: item['stock'],
                    price: item['price'],
                    iconData: item['icon'],
                    iconColor: item['color'],
                    onAddTap: () {
                      // Nanti ini dihubungkan ke KasirController untuk masuk keranjang
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("${item['name']} diklik!")),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
