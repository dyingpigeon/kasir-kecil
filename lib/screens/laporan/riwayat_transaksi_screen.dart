// lib/screens/laporan/riwayat_transaksi_screen.dart

import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
import 'package:kasir_kecil/controllers/laporan_controller.dart';
import 'package:kasir_kecil/widgets/card.dart';

class RiwayatTransaksiScreen extends StatefulWidget {
  const RiwayatTransaksiScreen({super.key});

  @override
  State<RiwayatTransaksiScreen> createState() => _RiwayatTransaksiScreenState();
}

class _RiwayatTransaksiScreenState extends State<RiwayatTransaksiScreen> {
  // late final LaporanController _controller;
  final LaporanController _controller = LaporanController();

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  String _selectedFilter = 'Semua';
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    // _controller = context.read<LaporanController>();

    // Load data pertama kali
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.loadAllTransaksi(reset: true);
    });

    // Pagination listener
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 100) {
      _controller.loadAllTransaksi();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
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
          "Riwayat Transaksi",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        centerTitle: true,
        actions: [
          // Toggle search
          IconButton(
            icon: Icon(
              _isSearching ? Icons.close : Icons.search,
              size: 20,
              color: colorScheme.onSurface,
            ),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchController.clear();
                  _controller.updateTransaksiSearch('');
                }
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // ── SEARCH BAR ──
          if (_isSearching) _buildSearchBar(colorScheme),

          // ── FILTER CHIPS ──
          _buildFilterChips(colorScheme),

          // ── CONTENT ──
          Expanded(
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, child) {
                if (_controller.isTxLoading &&
                    _controller.transaksiList.isEmpty) {
                  return Center(
                    child: CircularProgressIndicator(
                      color: colorScheme.primary,
                    ),
                  );
                }

                if (_controller.transaksiList.isEmpty) {
                  return _buildEmptyState(colorScheme);
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    await _controller.updateTransaksiFilter(_selectedFilter);
                  },
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    itemCount:
                        _controller.transaksiList.length +
                        (_controller.hasMoreTransaksi ? 1 : 0),
                    itemBuilder: (context, index) {
                      // Loading indicator di akhir list
                      if (index == _controller.transaksiList.length) {
                        return _buildLoadingIndicator(colorScheme);
                      }

                      final tx = _controller.transaksiList[index];
                      return _buildTransactionCard(tx, colorScheme);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SEARCH BAR
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildSearchBar(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: TextField(
        controller: _searchController,
        autofocus: true,
        onChanged: (value) {
          _controller.updateTransaksiSearch(value);
        },
        style: TextStyle(fontSize: 14, color: colorScheme.onSurface),
        decoration: InputDecoration(
          hintText: "Cari invoice...",
          hintStyle: TextStyle(
            color: colorScheme.onSurfaceVariant.withOpacity(0.5),
            fontSize: 14,
          ),
          prefixIcon: Icon(
            Icons.search,
            size: 20,
            color: colorScheme.onSurfaceVariant,
          ),
          filled: true,
          fillColor: colorScheme.surfaceContainerHighest.withOpacity(0.3),
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // FILTER CHIPS
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildFilterChips(ColorScheme colorScheme) {
    final filters = ['Semua', 'Lunas', 'Void'];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(
            Icons.filter_list,
            size: 16,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: filters.map((filter) {
                  final isSelected = _selectedFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _selectedFilter = filter);
                        _controller.updateTransaksiFilter(filter);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? colorScheme.primary
                              : colorScheme.surfaceContainerHighest.withOpacity(
                                  0.3,
                                ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected
                                ? colorScheme.primary
                                : colorScheme.outline.withOpacity(0.2),
                          ),
                        ),
                        child: Text(
                          filter,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? colorScheme.onPrimary
                                : colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // TRANSACTION CARD
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildTransactionCard(
    Map<String, dynamic> tx,
    ColorScheme colorScheme,
  ) {
    final bool isVoided = tx['status'] == 'voided';
    final String invoiceNumber = tx['invoice_number'] ?? '-';
    final String shortInvoice = invoiceNumber.contains('-')
        ? invoiceNumber.split('-').last
        : invoiceNumber;
    final double totalAmount = (tx['total_amount'] as num?)?.toDouble() ?? 0.0;
    final String createdAt = tx['created_at'] ?? '';
    final String dateStr = createdAt.length > 10
        ? createdAt.substring(0, 10)
        : createdAt;
    final String timeStr = createdAt.length > 16
        ? createdAt.substring(11, 16)
        : (createdAt.length > 10 ? createdAt.substring(11) : '');
    final double grossProfit = (tx['gross_profit'] as num?)?.toDouble() ?? 0.0;
    final String paymentMethod = tx['payment_method'] ?? '-';

    // Warna berdasarkan status
    final Color statusColor = isVoided
        ? colorScheme.error
        : colorScheme.primary;
    final String statusLabel = isVoided ? 'VOID' : 'LUNAS';

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: BaseProductCard(
        onTap: () => _showTransactionDetail(tx, colorScheme),
        showShadow: false,
        padding: const EdgeInsets.all(12),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── ROW 1: INVOICE + STATUS ──
            Row(
              children: [
                // Invoice icon
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    isVoided ? Icons.cancel_outlined : Icons.receipt_long,
                    size: 18,
                    color: statusColor,
                  ),
                ),
                const SizedBox(width: 12),

                // Invoice & date
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '#$shortInvoice',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: isVoided
                              ? colorScheme.onSurface.withOpacity(0.5)
                              : colorScheme.onSurface,
                          decoration: isVoided
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$dateStr • $timeStr',
                        style: TextStyle(
                          fontSize: 11,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),

                // Status badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // ── ROW 2: AMOUNT + PROFIT + PAYMENT ──
            Row(
              children: [
                // Total
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total',
                        style: TextStyle(
                          fontSize: 10,
                          color: colorScheme.onSurfaceVariant,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatRupiah(totalAmount),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: isVoided
                              ? colorScheme.onSurface.withOpacity(0.4)
                              : colorScheme.onSurface,
                          decoration: isVoided
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),

                // Profit (hanya jika tidak void)
                if (!isVoided) ...[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Laba',
                          style: TextStyle(
                            fontSize: 10,
                            color: colorScheme.onSurfaceVariant,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatRupiah(grossProfit),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: grossProfit >= 0
                                ? Colors.green.shade700
                                : colorScheme.error,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Payment method
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bayar',
                        style: TextStyle(
                          fontSize: 10,
                          color: colorScheme.onSurfaceVariant,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            paymentMethod == 'cash'
                                ? Icons.payments_outlined
                                : Icons.qr_code,
                            size: 14,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            paymentMethod == 'cash' ? 'Cash' : 'QRIS',
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // EMPTY STATE
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildEmptyState(ColorScheme colorScheme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 64,
            color: colorScheme.onSurfaceVariant.withOpacity(0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'Belum ada transaksi',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Transaksi akan muncul di sini setelah\nada penjualan yang tercatat',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: colorScheme.onSurfaceVariant.withOpacity(0.7),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // LOADING INDICATOR (pagination)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildLoadingIndicator(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: SizedBox(
          height: 24,
          width: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: colorScheme.primary,
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // DETAIL DIALOG
  // ═══════════════════════════════════════════════════════════════════════════

  void _showTransactionDetail(
    Map<String, dynamic> tx,
    ColorScheme colorScheme,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return FutureBuilder<Map<String, dynamic>>(
          future: _controller.loadDetailTransaksi(tx['id']),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return Center(
                child: CircularProgressIndicator(color: colorScheme.primary),
              );
            }

            final detail = snapshot.data!;
            final items = detail['items'] as List<dynamic>? ?? [];

            return DraggableScrollableSheet(
              initialChildSize: 0.7,
              minChildSize: 0.4,
              maxChildSize: 0.9,
              expand: false,
              builder: (context, scrollController) {
                return Column(
                  children: [
                    // Handle
                    Container(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colorScheme.onSurfaceVariant.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),

                    // Title
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'Detail Transaksi',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const Divider(),

                    // Items list
                    Expanded(
                      child: ListView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return _buildDetailItem(item, colorScheme);
                        },
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildDetailItem(Map<String, dynamic> item, ColorScheme colorScheme) {
    final String name = item['product_name'] ?? 'Produk';
    final int qty = (item['qty'] as num?)?.toInt() ?? 0;
    final int sellPrice = (item['sell_price'] as num?)?.toInt() ?? 0;
    final int subtotal = (item['subtotal'] as num?)?.toInt() ?? 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: BaseProductCard(
        showShadow: false,
        padding: const EdgeInsets.all(12),
        content: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$qty x ${_formatRupiah(sellPrice.toDouble())}',
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              _formatRupiah(subtotal.toDouble()),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // UTILS
  // ═══════════════════════════════════════════════════════════════════════════

  String _formatRupiah(double angka) {
    if (angka >= 1000000)
      return 'Rp ${(angka / 1000000).toStringAsFixed(1)} jt';
    if (angka >= 1000) return 'Rp ${(angka / 1000).toStringAsFixed(0)}rb';
    return 'Rp ${angka.toStringAsFixed(0)}';
  }
}
