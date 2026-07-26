import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kasir_kecil/controllers/produk_controller.dart';
import 'package:kasir_kecil/screens/audit/audit_detail_screen.dart';
import 'package:kasir_kecil/screens/audit/audit_resolusi_screen.dart';
import 'package:intl/intl.dart';

class AuditListScreen extends StatefulWidget {
  const AuditListScreen({super.key});

  @override
  State<AuditListScreen> createState() => _AuditListScreenState();
}

class _AuditListScreenState extends State<AuditListScreen> {
  late final ProdukController _produkController;
  final TextEditingController _searchController = TextEditingController();
  String _sortBy = 'default'; // default, name_asc, name_desc
  bool _isInitializing = true;

  @override
  void initState() {
    super.initState();
    _produkController = context.read<ProdukController>();
    _initAudit();
  }

  Future<void> _initAudit() async {
    setState(() => _isInitializing = true);

    // Cek apakah ada audit yang sedang berjalan
    final hasAuditBerjalan = await _produkController.cekAuditBerjalan();

    if (!hasAuditBerjalan) {
      // Mulai audit baru
      await _produkController.mulaiAuditSesi();
    }

    setState(() => _isInitializing = false);
  }

  List<Map<String, dynamic>> _getFilteredAndSortedItems() {
    var items = List<Map<String, dynamic>>.from(
      _produkController.activeAuditItems,
    );

    // Filter by search
    if (_searchController.text.isNotEmpty) {
      final keyword = _searchController.text.toLowerCase();
      items = items.where((item) {
        final name = (item['product_name'] ?? '').toString().toLowerCase();
        return name.contains(keyword);
      }).toList();
    }

    // Sort
    switch (_sortBy) {
      case 'name_asc':
        items.sort(
          (a, b) => (a['product_name'] ?? '').toString().compareTo(
            (b['product_name'] ?? '').toString(),
          ),
        );
        break;
      case 'name_desc':
        items.sort(
          (a, b) => (b['product_name'] ?? '').toString().compareTo(
            (a['product_name'] ?? '').toString(),
          ),
        );
        break;
      // Status grouping
      case 'status':
        items.sort((a, b) {
          final statusOrder = {'pending': 0, 'checked': 1, 'skipped': 2};
          final aStatus = statusOrder[a['status']] ?? 0;
          final bStatus = statusOrder[b['status']] ?? 0;
          return aStatus.compareTo(bStatus);
        });
        break;
      default:
        // Keep original order
        break;
    }

    return items;
  }

  // ──── PERBAIKAN UTAMA: _buildStatusIcon sekarang menggunakan colorScheme ────
  Widget _buildStatusIcon(BuildContext context, Map<String, dynamic> item) {
    final colorScheme = Theme.of(context).colorScheme;
    final status = item['status'] as String? ?? 'pending';
    final diff = (item['qty_diff'] as num?)?.toDouble() ?? 0.0;

    if (status == 'checked') {
      if (diff == 0) {
        // Sukses: stok sesuai
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer.withOpacity(0.3),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colorScheme.primary),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle, size: 16, color: colorScheme.primary),
              const SizedBox(width: 4),
              Text(
                'Sudah dicek',
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      } else {
        // Selisih (warning)
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: colorScheme.tertiaryContainer.withOpacity(0.4),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colorScheme.tertiary),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.warning_amber_rounded,
                size: 16,
                color: colorScheme.tertiary,
              ),
              const SizedBox(width: 4),
              Text(
                'Selisih ${diff > 0 ? "+" : ""}${diff.toInt()}',
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.tertiary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      }
    } else if (status == 'skipped') {
      // Dilewati
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colorScheme.outline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.skip_next,
              size: 16,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 4),
            Text(
              'Dilewati',
              style: TextStyle(
                fontSize: 12,
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    // Pending (belum dicek)
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.secondary),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.radio_button_unchecked,
            size: 16,
            color: colorScheme.secondary,
          ),
          const SizedBox(width: 4),
          Text(
            'Belum dicek',
            style: TextStyle(
              fontSize: 12,
              color: colorScheme.onSecondaryContainer,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _selesaikanAudit() async {
    if (_produkController.activeAuditId == null) return;

    final progress = _produkController.auditProgress;
    if (!progress['isComplete']) {
      final konfirmasi = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Konfirmasi'),
          content: Text(
            'Masih ada ${progress['pending']} produk yang belum dicek. '
            'Produk yang belum dicek akan otomatis dilewati.\n\n'
            'Tetap selesaikan audit?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Selesaikan'),
            ),
          ],
        ),
      );

      if (konfirmasi != true) return;

      for (final item in _produkController.activeAuditItems) {
        if (item['status'] == 'pending') {
          await _produkController.lewatiAuditItem(
            auditId: _produkController.activeAuditId!,
            auditItemId: item['id'] as int,
          );
        }
      }
    }

    // ── Simpan dulu sebelum reset ──────────────────────────────────
    final auditId = _produkController.activeAuditId!;
    final itemsSelisih = _produkController.activeAuditItems
        .where(
          (i) => i['status'] == 'checked' && (i['qty_diff'] as num? ?? 0) != 0,
        )
        .toList();

    // Baru selesaikan — ini yang reset _activeAuditId & _activeAuditItems
    await _produkController.selesaikanAudit(auditId);

    if (mounted) {
      if (itemsSelisih.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Audit selesai! Semua stok sesuai.'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      } else {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AuditResolusiScreen(
              auditId: auditId, // pakai yang sudah disimpan
              itemsSelisih: itemsSelisih, // pakai yang sudah disimpan
            ),
          ),
        );
        if (mounted) Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (_isInitializing) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                'Mempersiapkan audit...',
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _produkController,
          builder: (context, child) {
            final progress = _produkController.auditProgress;
            final items = _getFilteredAndSortedItems();
            final today = DateFormat(
              'dd MMM yyyy',
              'id_ID',
            ).format(DateTime.now());

            return Column(
              children: [
                // ==========================================
                // HEADER & PROGRES
                // ==========================================
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    border: Border(
                      bottom: BorderSide(color: colorScheme.outlineVariant),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Mode Audit Fisik',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          Text(
                            today,
                            style: TextStyle(
                              fontSize: 13,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Progress text
                      Text(
                        'Progres audit  ${progress['checked']} / ${progress['total']} produk',
                        style: TextStyle(
                          fontSize: 13,
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Progress bar (warna hijau sukses diganti primary)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress['percentage'],
                          minHeight: 8,
                          backgroundColor: colorScheme.surfaceContainerHighest,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            progress['percentage'] == 1.0
                                ? colorScheme
                                      .primary // ganti dari Colors.green
                                : colorScheme.primary,
                          ),
                        ),
                      ),

                      // Legend (menggunakan colorScheme untuk ikon & teks)
                      if (progress['skipped'] > 0) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              Icons.skip_next,
                              size: 14,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${progress['skipped']} dilewati',
                              style: TextStyle(
                                fontSize: 11,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(width: 12),
                            if (progress['pending'] > 0) ...[
                              Icon(
                                Icons.radio_button_unchecked,
                                size: 14,
                                color: colorScheme.secondary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${progress['pending']} belum dicek',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: colorScheme.secondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                // ==========================================
                // SEARCH & SORT BAR
                // ==========================================
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: '🔍 Cari produk...',
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(
                                color: colorScheme.outline,
                              ),
                            ),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear, size: 18),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {});
                                    },
                                  )
                                : null,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      PopupMenuButton<String>(
                        onSelected: (value) {
                          setState(() => _sortBy = value);
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'default',
                            child: Text('Urut: Default'),
                          ),
                          const PopupMenuItem(
                            value: 'name_asc',
                            child: Text('Nama A-Z'),
                          ),
                          const PopupMenuItem(
                            value: 'name_desc',
                            child: Text('Nama Z-A'),
                          ),
                          const PopupMenuItem(
                            value: 'status',
                            child: Text('Status'),
                          ),
                        ],
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: colorScheme.outline),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Sort',
                                style: TextStyle(color: colorScheme.onSurface),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.arrow_drop_down,
                                size: 20,
                                color: colorScheme.onSurface,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // ==========================================
                // LIST PRODUK
                // ==========================================
                Expanded(
                  child: items.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.search_off,
                                size: 48,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Produk tidak ditemukan',
                                style: TextStyle(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final item = items[index];
                            final status =
                                item['status'] as String? ?? 'pending';
                            final qtySystem =
                                (item['qty_system'] as num?)?.toDouble() ?? 0.0;
                            final qtyPhysical = (item['qty_physical'] as num?)
                                ?.toDouble();

                            // Warna border card berdasarkan status (pakai colorScheme)
                            Color borderColor;
                            if (status == 'checked') {
                              borderColor =
                                  qtyPhysical != null &&
                                      qtyPhysical != qtySystem
                                  ? colorScheme
                                        .tertiary // selisih: kuning
                                  : colorScheme.primary; // sesuai: teal
                            } else {
                              borderColor = colorScheme.outlineVariant;
                            }

                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(color: borderColor),
                              ),
                              child: InkWell(
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => AuditDetailScreen(
                                        auditItemId: item['id'] as int,
                                      ),
                                    ),
                                  );
                                  setState(() {});
                                },
                                borderRadius: BorderRadius.circular(12),
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item['product_name'] ?? 'Produk',
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                                color: colorScheme.onSurface,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Stok sistem: ${qtySystem.toInt()} ${item['unit'] ?? 'pcs'}',
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                            ),
                                            if (qtyPhysical != null) ...[
                                              const SizedBox(height: 2),
                                              Text(
                                                'Fisik: ${qtyPhysical.toInt()} ${item['unit'] ?? 'pcs'}',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w500,
                                                  color:
                                                      qtyPhysical != qtySystem
                                                      ? colorScheme.tertiary
                                                      : colorScheme.primary,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      // Panggil _buildStatusIcon dengan context
                                      _buildStatusIcon(context, item),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),

                // ==========================================
                // BOTTOM BUTTON
                // ==========================================
                if (progress['isComplete'] || progress['checked'] > 0)
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _selesaikanAudit,
                          icon: const Icon(Icons.check_circle_outline),
                          label: Text(
                            progress['isComplete']
                                ? 'Selesaikan Audit'
                                : 'Selesaikan Audit (${progress['pending']} belum dicek)',
                          ),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            backgroundColor: progress['isComplete']
                                ? colorScheme
                                      .primary // ganti Colors.green
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
