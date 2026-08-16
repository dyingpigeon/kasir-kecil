// lib/screens/setting/edit_profil_toko_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kasir_kecil/controllers/app_setting_controller.dart';
import 'package:kasir_kecil/widgets/card.dart';

class EditProfilTokoScreen extends StatefulWidget {
  const EditProfilTokoScreen({super.key});

  @override
  State<EditProfilTokoScreen> createState() => _EditProfilTokoScreenState();
}

class _EditProfilTokoScreenState extends State<EditProfilTokoScreen> {
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Ambil data awal dari controller setelah frame pertama
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final controller = context.read<AppSettingController>();
      _nameController.text = controller.storeName;
      _addressController.text = controller.storeAddress;
      _phoneController.text = controller.storePhone;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    // 1. Konfirmasi dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi'),
        content: const Text('Benar ingin mengubah data profil toko?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, Simpan'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    // 2. Simpan ke database melalui controller
    final controller = context.read<AppSettingController>();
    await controller.updateStoreProfile(
      name: _nameController.text,
      address: _addressController.text,
      phone: _phoneController.text,
    );

    if (!mounted) return;

    // 3. Feedback sukses & kembali
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profil toko berhasil diperbarui'),
        backgroundColor: Colors.green,
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            size: 18,
            color: colorScheme.onSurface,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Profil Toko',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.check, color: colorScheme.primary),
            onPressed: _saveProfile,
            tooltip: 'Simpan',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header section (mengikuti gaya NotificationScreen)
            _buildSectionHeader(
              context,
              title: 'INFORMASI TOKO',
              subtitle: 'Data dasar toko yang muncul di struk dan aplikasi',
            ),
            const SizedBox(height: 12),

            // Nama Toko
            InputCard(
              icon: Icons.store,
              label: 'NAMA TOKO',
              description: 'Nama yang muncul di struk',
              child: _buildTextField(
                context,
                controller: _nameController,
                hint: 'Contoh: Toko Maju Jaya',
                textInputAction: TextInputAction.next,
              ),
            ),
            const SizedBox(height: 12),

            // Alamat
            InputCard(
              icon: Icons.location_on_outlined,
              label: 'ALAMAT',
              description: 'Alamat lengkap toko',
              child: _buildTextField(
                context,
                controller: _addressController,
                hint: 'Jl. Contoh No. 1, Pontianak',
                textInputAction: TextInputAction.next,
                maxLines: 2,
              ),
            ),
            const SizedBox(height: 12),

            // Telepon
            InputCard(
              icon: Icons.phone_outlined,
              label: 'TELEPON',
              description: 'Nomor yang dapat dihubungi',
              child: _buildTextField(
                context,
                controller: _phoneController,
                hint: '0812-xxxx-xxxx',
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
              ),
            ),
            const SizedBox(height: 24),

            // Info footer
            BaseProductCard(
              content: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 20,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Pastikan data yang dimasukkan benar sebelum menyimpan. '
                      'Perubahan akan langsung diterapkan.',
                      style: TextStyle(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // ─── Widget helpers (identik dengan NotificationScreen) ───

  Widget _buildSectionHeader(
    BuildContext context, {
    required String title,
    required String subtitle,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: colorScheme.onSurfaceVariant,
            fontSize: 13,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildTextField(
    BuildContext context, {
    required TextEditingController controller,
    String? hint,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    int maxLines = 1,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      maxLines: maxLines,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          color: colorScheme.onSurfaceVariant.withOpacity(0.5),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
      ),
    );
  }
}