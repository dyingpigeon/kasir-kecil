import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
// Import semua file tabel tadi
import 'tables/inventory_tables.dart';
import 'tables/sales_tables.dart';
import 'tables/system_tables.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('padeharang_pos.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(
      path,
      version: 1,
      // onCreate: _createDB,
      // Penting: Aktifkan Foreign Key support di SQLite
      onConfigure: (db) async => await db.execute('PRAGMA foreign_keys = ON'),
    );
  }

  // Future _createDB(Database db, int version) async {
  //   // ==========================================
  //   // 1. TIER INDEPENDEN (Tidak punya Foreign Key)
  //   // ==========================================
  //   await db.execute(SystemTables.createAppConfig);
  //   await db.execute(SystemTables.createBackupLogs);
  //   await db.execute(SystemTables.createSyncLogs);
  //   await db.execute(InventoryTables.createCategories);
  //   await db.execute(SalesTables.createDailyClosings);

  //   // ==========================================
  //   // 2. TIER LEVEL 1 (Bergantung pada tabel independen)
  //   // ==========================================
  //   // Bergantung pada 'categories'
  //   await db.execute(InventoryTables.createProducts);

  //   // Bergantung pada diri sendiri (Tidak ada FK, tapi secara logika ditaruh di sini)
  //   await db.execute(SalesTables.createTransactions);

  //   // ==========================================
  //   // 3. TIER LEVEL 2 (Bergantung pada Level 1)
  //   // ==========================================
  //   // Bergantung pada 'products'
  //   await db.execute(InventoryTables.createProductNotes);
  //   await db.execute(InventoryTables.createStockBatches);
  //   await db.execute(InventoryTables.createNotificationLogs);

  //   // Bergantung pada 'transactions' & 'products'
  //   await db.execute(SalesTables.createTransactionItems);

  //   // ==========================================
  //   // 4. TIER LEVEL 3 (Bergantung pada Level 2)
  //   // ==========================================
  //   // Bergantung pada 'transaction_items' & 'stock_batches'
  //   await db.execute(SalesTables.createStockDeductions);
  // }

  // ====================================================
  // AREA FUNGSI TRANSAKSI
  // ====================================================

  // MASUKKAN KODE INI KE DALAM FILE database_helper_new.dart 
// (taruh di bagian bawah, setelah fungsi getDailyTransactions dll)

  // ====================================================
  // AREA FUNGSI TRANSAKSI (MIGRASI DARI KODE LAMA)
  // ====================================================

  /// PENTING: Di DBML V2, mode kalkulator murni sudah dihapus.
  /// Namun jika kamu butuh "Transaksi Cepat", kita simulasikan sebagai 
  /// produk jasa bernama "Transaksi Cepat" (tanpa HPP).
  Future<void> simpanTransaksiCepat(double totalNominal) async {
    final db = await instance.database;

    await db.transaction((txn) async {
      final now = DateTime.now();
      final invoiceNumber =
          "TRX-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}";

      // 1. Insert Header Transaksi
      // Karena ini transaksi cepat (kalkulator), HPP = 0, Gross Profit = Full Nominal
      int transactionId = await txn.insert('transactions', {
        'invoice_number': invoiceNumber,
        'total_amount': totalNominal,
        'amount_paid': totalNominal,
        'change_amount': 0.0,
        'total_hpp': 0.0, // Wajib di V2
        'gross_profit': totalNominal, // Wajib di V2
        'status': 'completed',
        // 'cashier_device': 'HP Kasir Utama', // Hapus ini, tidak ada di DBML V2
      });

      // 2. Insert Item Bayangan (Karena di V2 tidak boleh ada trx tanpa item)
      await txn.insert('transaction_items', {
        'transaction_id': transactionId,
        'product_id': null, // Boleh null untuk item custom/cepat
        'product_name': 'Manual / Transaksi Cepat',
        'product_type': 'service', // Dianggap jasa agar tidak motong stok
        'sell_price': totalNominal,
        'hpp_per_unit': 0.0,
        'qty': 1.0,
        'subtotal': totalNominal,
        'total_hpp': 0.0,
      });

      print("✅ Transaksi Cepat $invoiceNumber berhasil disimpan");
    });
  }

  // ====================================================
  // AREA FUNGSI TRANSAKSI LENGKAP (DISESUAIKAN V2)
  // ====================================================

  Future<void> simpanTransaksiLengkap(
    double totalNominal,
    List<Map<String, dynamic>> keranjang,
  ) async {
    final db = await instance.database;

    await db.transaction((txn) async {
      final now = DateTime.now();
      final invoiceNumber =
          "TRX-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}";

      // Hitung Total HPP dari seluruh isi keranjang
      double totalHppSemuaItem = 0.0;
      for (var item in keranjang) {
        // Asumsikan data dari UI sudah menyediakan total_hpp per item. 
        // Jika belum, default ke 0.0
        double hppItem = item['total_hpp'] ?? 0.0; 
        totalHppSemuaItem += hppItem;
      }
      
      double grossProfit = totalNominal - totalHppSemuaItem;

      // 1. Simpan ke tabel induk (transactions) - Sesuai Skema V2
      int transactionId = await txn.insert('transactions', {
        'invoice_number': invoiceNumber,
        'total_amount': totalNominal,
        'amount_paid': totalNominal,
        'change_amount': 0.0,
        'total_hpp': totalHppSemuaItem,
        'gross_profit': grossProfit,
        'status': 'completed',
      });

      // 2. Looping keranjang
      for (var item in keranjang) {
        await txn.insert('transaction_items', {
          'transaction_id': transactionId,
          'product_id': item['product_id'],
          'product_name': item['product_name'],
          'product_type': item['product_type'] ?? 'physical', // Wajib di V2
          'sell_price': item['sell_price'],
          'hpp_per_unit': item['hpp_per_unit'] ?? 0.0, // Wajib di V2
          'qty': item['qty'],
          'subtotal': item['subtotal'],
          'total_hpp': item['total_hpp'] ?? 0.0, // Wajib di V2
        });
        
        // Catatan: Untuk implementasi nyata nanti, kamu harus menambah logika
        // insert ke tabel 'stock_deductions' dan update 'stock_batches' 
        // menggunakan prinsip FIFO di dalam loop ini.
      }

      print("✅ Transaksi $invoiceNumber dan ${keranjang.length} item berhasil disimpan!");
    });
  }

  // ====================================================
  // AREA DEBUGGING (Hanya untuk testing)
  // ====================================================

  Future<void> cekIsiTabelTransaksi() async {
    final db = await instance.database;

    print("\n========== CEK DATABASE MULAI ==========");
    
    final List<Map<String, dynamic>> transaksi = await db.query('transactions');
    print("📋 TABEL TRANSACTIONS (${transaksi.length} data):");
    for (var row in transaksi) {
      print("ID: ${row['id']} | Nota: ${row['invoice_number']} | Total: Rp ${row['total_amount']} | Gross Profit: Rp ${row['gross_profit']}");
    }

    print("----------------------------------------");

    final List<Map<String, dynamic>> items = await db.query('transaction_items');
    print("🛒 TABEL TRANSACTION_ITEMS (${items.length} data):");
    for (var row in items) {
      print("Item ID: ${row['id']} | Trx ID: ${row['transaction_id']} | Nama: ${row['product_name']} | Type: ${row['product_type']}");
    }

    print("========== CEK DATABASE SELESAI ==========\n");
  }
}
