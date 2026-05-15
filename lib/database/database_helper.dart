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
      onCreate: _createDB,
      // Penting: Aktifkan Foreign Key support di SQLite
      onConfigure: (db) async => await db.execute('PRAGMA foreign_keys = ON'),
    );
  }

  Future _createDB(Database db, int version) async {
    // ==========================================
    // 1. TIER INDEPENDEN (Tidak punya Foreign Key)
    // ==========================================
    await db.execute(SystemTables.createAppConfig);
    await db.execute(SystemTables.createBackupLogs);
    await db.execute(SystemTables.createSyncLogs);
    await db.execute(InventoryTables.createCategories);
    await db.execute(SalesTables.createDailyClosings);

    // ==========================================
    // 2. TIER LEVEL 1 (Bergantung pada tabel independen)
    // ==========================================
    // Bergantung pada 'categories'
    await db.execute(InventoryTables.createProducts);

    // Bergantung pada diri sendiri (Tidak ada FK, tapi secara logika ditaruh di sini)
    await db.execute(SalesTables.createTransactions);

    // ==========================================
    // 3. TIER LEVEL 2 (Bergantung pada Level 1)
    // ==========================================
    // Bergantung pada 'products'
    await db.execute(InventoryTables.createProductNotes);
    await db.execute(InventoryTables.createStockBatches);
    await db.execute(InventoryTables.createNotificationLogs);

    // Bergantung pada 'transactions' & 'products'
    await db.execute(SalesTables.createTransactionItems);

    // ==========================================
    // 4. TIER LEVEL 3 (Bergantung pada Level 2)
    // ==========================================
    // Bergantung pada 'transaction_items' & 'stock_batches'
    await db.execute(SalesTables.createStockDeductions);
  }

  // ====================================================
  // AREA FUNGSI TRANSAKSI
  // ====================================================

  Future<void> simpanTransaksiCepat(double totalNominal) async {
    final db = await instance.database;

    // 1. Buat Nomor Invoice Otomatis (Format: TRX-TahunBulanTanggal-JamMenitDetik)
    final now = DateTime.now();
    // Contoh hasil: TRX-20260515-131044
    final invoiceNumber =
        "TRX-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}";

    // 2. Masukkan ke tabel transactions
    await db.insert('transactions', {
      'invoice_number': invoiceNumber,
      'total_amount': totalNominal,
      'amount_paid':
          totalNominal, // Asumsi uang pas untuk skenario numpad cepat
      'change_amount': 0.0,
      'status': 'completed',
      'cashier_device':
          'HP Kasir Utama', // Bisa disesuaikan nanti dengan device name
    });

    print(
      "✅ Transaksi $invoiceNumber berhasil disimpan dengan nominal Rp $totalNominal",
    );
  }

  // ====================================================
  // AREA FUNGSI TRANSAKSI LENGKAP
  // ====================================================

  Future<void> simpanTransaksiLengkap(
    double totalNominal,
    List<Map<String, dynamic>> keranjang,
  ) async {
    final db = await instance.database;

    // Menggunakan db.transaction agar penyimpanan ke 2 tabel aman
    await db.transaction((txn) async {
      final now = DateTime.now();
      final invoiceNumber =
          "TRX-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}";

      // 1. Simpan ke tabel induk (transactions)
      int transactionId = await txn.insert('transactions', {
        'invoice_number': invoiceNumber,
        'total_amount': totalNominal,
        'amount_paid': totalNominal,
        'change_amount': 0.0,
        'status': 'completed',
        'cashier_device': 'HP Kasir Utama',
      });

      // 2. Looping keranjang, simpan isinya ke tabel anak (transaction_items)
      for (var item in keranjang) {
        await txn.insert('transaction_items', {
          'transaction_id':
              transactionId, // Hubungkan dengan ID transaksi di atas
          'product_id': item['product_id'],
          'product_name': item['product_name'],
          'sell_price': item['sell_price'],
          'qty': item['qty'],
          'subtotal': item['subtotal'],
        });
      }

      print(
        "✅ Transaksi $invoiceNumber dan ${keranjang.length} item berhasil disimpan!",
      );
    });
  }


  // ====================================================
  // AREA DEBUGGING (Hanya untuk testing)
  // ====================================================

  Future<void> cekIsiTabelTransaksi() async {
    final db = await instance.database;

    print("\n========== CEK DATABASE MULAI ==========");
    
    // 1. Cek Tabel Transaksi Induk
    final List<Map<String, dynamic>> transaksi = await db.query('transactions');
    print("📋 TABEL TRANSACTIONS (${transaksi.length} data):");
    for (var row in transaksi) {
      print("ID: ${row['id']} | Nota: ${row['invoice_number']} | Total: Rp ${row['total_amount']} | Waktu: ${row['created_at']}");
    }

    print("----------------------------------------");

    // 2. Cek Tabel Item Transaksi
    final List<Map<String, dynamic>> items = await db.query('transaction_items');
    print("🛒 TABEL TRANSACTION_ITEMS (${items.length} data):");
    for (var row in items) {
      print("Item ID: ${row['id']} | Trx ID: ${row['transaction_id']} | Nama: ${row['product_name']} | Subtotal: Rp ${row['subtotal']}");
    }

    print("========== CEK DATABASE SELESAI ==========\n");
  }
}
