// // import 'package:sqflite/sqflite.dart';
// // import 'package:path/path.dart';

// // class DatabaseHelperNew {
// //   static const String _databaseName = "kasir_digital.db";
// //   static const int _databaseVersion = 2;

// //   // Singleton instance
// //   DatabaseHelperNew._privateConstructor();
// //   static final DatabaseHelperNew instance =
// //       DatabaseHelperNew._privateConstructor();

// //   static Database? _database;

// //   Future<Database> get database async {
// //     if (_database != null) return _database!;
// //     _database = await _initDatabase();
// //     return _database!;
// //   }

// //   Future<Database> _initDatabase() async {
// //     String path = join(await getDatabasesPath(), _databaseName);
// //     return await openDatabase(
// //       path,
// //       version: _databaseVersion,
// //       onCreate: _onCreate,
// //       onConfigure: _onConfigure,
// //     );
// //   }

// //   // Aktifkan Foreign Key Constraints di SQLite
// //   Future _onConfigure(Database db) async {
// //     await db.execute('PRAGMA foreign_keys = ON');
// //   }

// //   Future _onCreate(Database db, int version) async {
// //     // 1. APP_SETTINGS
// //     await db.execute("""
// //       CREATE TABLE app_settings (
// //         key TEXT PRIMARY KEY,
// //         value TEXT NOT NULL,
// //         note TEXT
// //       )
// //     """);

// //     // 2. CATEGORIES
// //     await db.execute("""
// //       CREATE TABLE categories (
// //         id INTEGER PRIMARY KEY AUTOINCREMENT,
// //         name TEXT NOT NULL UNIQUE,
// //         created_at TEXT DEFAULT (datetime('now','localtime')),
// //         updated_at TEXT DEFAULT (datetime('now','localtime'))
// //       )
// //     """);

// //     // 3. PRODUCTS
// //     await db.execute("""
// //       CREATE TABLE products (
// //         id INTEGER PRIMARY KEY AUTOINCREMENT,
// //         name TEXT NOT NULL,
// //         category_id INTEGER,
// //         type TEXT NOT NULL DEFAULT 'physical' CHECK (type IN ('physical','service')),
// //         sell_price REAL NOT NULL DEFAULT 0 CHECK (sell_price >= 0),
// //         unit TEXT NOT NULL DEFAULT 'pcs',
// //         barcode TEXT UNIQUE,
// //         is_active INTEGER NOT NULL DEFAULT 1,
// //         is_prepopulated INTEGER NOT NULL DEFAULT 0,
// //         manufacturer TEXT,
// //         image_path TEXT,
// //         created_at TEXT DEFAULT (datetime('now','localtime')),
// //         updated_at TEXT DEFAULT (datetime('now','localtime')),
// //         FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE SET NULL
// //       )
// //     """);

// //     // Indexes for PRODUCTS
// //     await db.execute(
// //       "CREATE INDEX idx_products_barcode ON products (barcode);",
// //     );
// //     await db.execute("CREATE INDEX idx_products_name ON products (name);");
// //     await db.execute(
// //       "CREATE INDEX idx_products_active ON products (is_active);",
// //     );
// //     await db.execute("CREATE INDEX idx_products_type ON products (type);");

// //     // 4. BARCODE_ALIASES
// //     await db.execute("""
// //       CREATE TABLE barcode_aliases (
// //         id INTEGER PRIMARY KEY AUTOINCREMENT,
// //         product_id INTEGER NOT NULL,
// //         barcode TEXT NOT NULL UNIQUE,
// //         note TEXT,
// //         is_active INTEGER NOT NULL DEFAULT 1,
// //         created_at TEXT DEFAULT (datetime('now','localtime')),
// //         FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE
// //       )
// //     """);
// //     await db.execute(
// //       "CREATE INDEX idx_barcode_aliases_product ON barcode_aliases (product_id);",
// //     );
// //     await db.execute(
// //       "CREATE INDEX idx_barcode_aliases_barcode ON barcode_aliases (barcode);",
// //     );

// //     // 5. PRODUCT_NOTES
// //     await db.execute("""
// //       CREATE TABLE product_notes (
// //         id INTEGER PRIMARY KEY AUTOINCREMENT,
// //         product_id INTEGER NOT NULL,
// //         note TEXT NOT NULL,
// //         created_at TEXT DEFAULT (datetime('now','localtime')),
// //         updated_at TEXT DEFAULT (datetime('now','localtime')),
// //         FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE
// //       )
// //     """);
// //     await db.execute(
// //       "CREATE INDEX idx_product_notes_product ON product_notes (product_id);",
// //     );

// //     // 6. STOCK_BATCHES
// //     await db.execute("""
// //       CREATE TABLE stock_batches (
// //         id INTEGER PRIMARY KEY AUTOINCREMENT,
// //         product_id INTEGER NOT NULL,
// //         purchase_price REAL NOT NULL DEFAULT 0,
// //         qty_initial REAL NOT NULL,
// //         qty_remaining REAL NOT NULL,
// //         barcode_at_batch TEXT,
// //         received_at TEXT DEFAULT (datetime('now','localtime')),
// //         receipt_photo TEXT,
// //         note TEXT,
// //         created_at TEXT DEFAULT (datetime('now','localtime')),
// //         updated_at TEXT DEFAULT (datetime('now','localtime')),
// //         FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE
// //       )
// //     """);
// //     await db.execute(
// //       "CREATE INDEX idx_stock_batches_product ON stock_batches (product_id);",
// //     );
// //     await db.execute(
// //       "CREATE INDEX idx_stock_batches_fifo ON stock_batches (product_id, received_at);",
// //     );

// //     // 7. TRANSACTIONS
// //     await db.execute("""
// //       CREATE TABLE transactions (
// //         id INTEGER PRIMARY KEY AUTOINCREMENT,
// //         invoice_number TEXT NOT NULL UNIQUE,
// //         total_amount REAL NOT NULL DEFAULT 0,
// //         amount_paid REAL NOT NULL DEFAULT 0,
// //         change_amount REAL NOT NULL DEFAULT 0,
// //         total_hpp REAL NOT NULL DEFAULT 0,
// //         gross_profit REAL NOT NULL DEFAULT 0,
// //         status TEXT NOT NULL DEFAULT 'completed' CHECK (status IN ('completed','voided')),
// //         voided_at TEXT,
// //         void_reason TEXT,
// //         note TEXT,
// //         created_at TEXT DEFAULT (datetime('now','localtime')),
// //         updated_at TEXT DEFAULT (datetime('now','localtime'))
// //       )
// //     """);
// //     await db.execute(
// //       "CREATE INDEX idx_transactions_date ON transactions (created_at);",
// //     );
// //     await db.execute(
// //       "CREATE INDEX idx_transactions_status ON transactions (status);",
// //     );
// //     await db.execute(
// //       "CREATE INDEX idx_transactions_invoice ON transactions (invoice_number);",
// //     );

// //     // 8. TRANSACTION_ITEMS
// //     await db.execute("""
// //       CREATE TABLE transaction_items (
// //         id INTEGER PRIMARY KEY AUTOINCREMENT,
// //         transaction_id INTEGER NOT NULL,
// //         product_id INTEGER,
// //         product_name TEXT NOT NULL,
// //         product_type TEXT NOT NULL CHECK (product_type IN ('physical','service')),
// //         sell_price REAL NOT NULL,
// //         hpp_per_unit REAL NOT NULL DEFAULT 0,
// //         qty REAL NOT NULL,
// //         subtotal REAL NOT NULL,
// //         total_hpp REAL NOT NULL DEFAULT 0,
// //         created_at TEXT DEFAULT (datetime('now','localtime')),
// //         FOREIGN KEY (transaction_id) REFERENCES transactions (id) ON DELETE CASCADE,
// //         FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE SET NULL
// //       )
// //     """);
// //     await db.execute(
// //       "CREATE INDEX idx_tx_items_transaction ON transaction_items (transaction_id);",
// //     );
// //     await db.execute(
// //       "CREATE INDEX idx_tx_items_product ON transaction_items (product_id);",
// //     );

// //     // 9. STOCK_DEDUCTIONS
// //     await db.execute("""
// //       CREATE TABLE stock_deductions (
// //         id INTEGER PRIMARY KEY AUTOINCREMENT,
// //         transaction_item_id INTEGER NOT NULL,
// //         batch_id INTEGER NOT NULL,
// //         qty_deducted REAL NOT NULL,
// //         hpp_per_unit REAL NOT NULL,
// //         created_at TEXT DEFAULT (datetime('now','localtime')),
// //         FOREIGN KEY (transaction_item_id) REFERENCES transaction_items (id) ON DELETE CASCADE,
// //         FOREIGN KEY (batch_id) REFERENCES stock_batches (id) ON DELETE CASCADE
// //       )
// //     """);
// //     await db.execute(
// //       "CREATE INDEX idx_deductions_item ON stock_deductions (transaction_item_id);",
// //     );
// //     await db.execute(
// //       "CREATE INDEX idx_deductions_batch ON stock_deductions (batch_id);",
// //     );

// //     // 12. AUDIT_SESSIONS (Dibuat lebih dulu karena direferensikan oleh loss_logs)
// //     await db.execute("""
// //       CREATE TABLE audit_sessions (
// //         id INTEGER PRIMARY KEY AUTOINCREMENT,
// //         started_at TEXT NOT NULL,
// //         finished_at TEXT,
// //         status TEXT NOT NULL DEFAULT 'in_progress' CHECK (status IN ('in_progress','completed','cancelled')),
// //         total_products INTEGER DEFAULT 0,
// //         total_checked INTEGER DEFAULT 0,
// //         total_skipped INTEGER DEFAULT 0,
// //         total_discrepancy INTEGER DEFAULT 0,
// //         total_loss_value REAL DEFAULT 0,
// //         note TEXT,
// //         created_at TEXT DEFAULT (datetime('now','localtime'))
// //       )
// //     """);

// //     // 10. LOSS_LOGS
// //     await db.execute("""
// //       CREATE TABLE loss_logs (
// //         id INTEGER PRIMARY KEY AUTOINCREMENT,
// //         product_id INTEGER NOT NULL,
// //         batch_id INTEGER NOT NULL,
// //         loss_type TEXT NOT NULL CHECK (loss_type IN ('expired','damaged','stolen','lost','unknown')),
// //         qty_lost REAL NOT NULL,
// //         modal_per_unit REAL NOT NULL,
// //         total_loss REAL NOT NULL,
// //         incident_date TEXT NOT NULL,
// //         note TEXT,
// //         source TEXT NOT NULL DEFAULT 'manual' CHECK (source IN ('manual','audit')),
// //         audit_id INTEGER,
// //         created_at TEXT DEFAULT (datetime('now','localtime')),
// //         FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE,
// //         FOREIGN KEY (batch_id) REFERENCES stock_batches (id) ON DELETE CASCADE,
// //         FOREIGN KEY (audit_id) REFERENCES audit_sessions (id) ON DELETE SET NULL
// //       )
// //     """);
// //     await db.execute(
// //       "CREATE INDEX idx_loss_product ON loss_logs (product_id);",
// //     );
// //     await db.execute("CREATE INDEX idx_loss_batch ON loss_logs (batch_id);");
// //     await db.execute("CREATE INDEX idx_loss_audit ON loss_logs (audit_id);");

// //     // 11. CORRECTION_LOGS
// //     await db.execute("""
// //       CREATE TABLE correction_logs (
// //         id INTEGER PRIMARY KEY AUTOINCREMENT,
// //         batch_id INTEGER NOT NULL,
// //         product_id INTEGER NOT NULL,
// //         qty_before REAL NOT NULL,
// //         qty_after REAL NOT NULL,
// //         qty_diff REAL NOT NULL,
// //         reason TEXT NOT NULL,
// //         created_at TEXT DEFAULT (datetime('now','localtime')),
// //         FOREIGN KEY (batch_id) REFERENCES stock_batches (id) ON DELETE CASCADE,
// //         FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE
// //       )
// //     """);
// //     await db.execute(
// //       "CREATE INDEX idx_correction_batch ON correction_logs (batch_id);",
// //     );
// //     await db.execute(
// //       "CREATE INDEX idx_correction_product ON correction_logs (product_id);",
// //     );

// //     // 13. AUDIT_ITEMS
// //     await db.execute("""
// //       CREATE TABLE audit_items (
// //         id INTEGER PRIMARY KEY AUTOINCREMENT,
// //         audit_id INTEGER NOT NULL,
// //         product_id INTEGER NOT NULL,
// //         qty_system REAL NOT NULL,
// //         qty_physical REAL,
// //         qty_diff REAL,
// //         status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','checked','skipped')),
// //         discrepancy_cause TEXT,
// //         resolved INTEGER NOT NULL DEFAULT 0,
// //         created_at TEXT DEFAULT (datetime('now','localtime')),
// //         FOREIGN KEY (audit_id) REFERENCES audit_sessions (id) ON DELETE CASCADE,
// //         FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE
// //       )
// //     """);
// //     await db.execute(
// //       "CREATE INDEX idx_audit_items_session ON audit_items (audit_id);",
// //     );
// //     await db.execute(
// //       "CREATE INDEX idx_audit_items_product ON audit_items (product_id);",
// //     );

// //     // 14. DAILY_CLOSINGS
// //     await db.execute("""
// //       CREATE TABLE daily_closings (
// //         id INTEGER PRIMARY KEY AUTOINCREMENT,
// //         period_year INTEGER NOT NULL,
// //         period_month INTEGER NOT NULL,
// //         closed_at TEXT NOT NULL,
// //         total_transactions INTEGER NOT NULL DEFAULT 0,
// //         total_revenue REAL NOT NULL DEFAULT 0,
// //         total_hpp REAL NOT NULL DEFAULT 0,
// //         gross_profit REAL NOT NULL DEFAULT 0,
// //         total_loss REAL NOT NULL DEFAULT 0,
// //         net_profit REAL NOT NULL DEFAULT 0,
// //         stock_snapshot_json TEXT,
// //         summary_json TEXT,
// //         created_at TEXT DEFAULT (datetime('now','localtime'))
// //       )
// //     """);
// //     await db.execute(
// //       "CREATE UNIQUE INDEX idx_closings_period ON daily_closings (period_year, period_month);",
// //     );

// //     // 15. BACKUP_LOGS
// //     await db.execute("""
// //       CREATE TABLE backup_logs (
// //         id INTEGER PRIMARY KEY AUTOINCREMENT,
// //         type TEXT NOT NULL CHECK (type IN ('local','google_drive')),
// //         "trigger" TEXT NOT NULL CHECK ("trigger" IN ('auto','manual')),
// //         status TEXT NOT NULL DEFAULT 'success' CHECK (status IN ('success','failed','partial')),
// //         file_ref TEXT,
// //         file_size INTEGER,
// //         error_msg TEXT,
// //         created_at TEXT DEFAULT (datetime('now','localtime'))
// //       )
// //     """);

// //     // 16. SECURITY_LOGS
// //     await db.execute("""
// //       CREATE TABLE security_logs (
// //         id INTEGER PRIMARY KEY AUTOINCREMENT,
// //         event_type TEXT NOT NULL CHECK (event_type IN ('unlock_success','unlock_failed','app_locked','timeout_locked')),
// //         method TEXT,
// //         created_at TEXT DEFAULT (datetime('now','localtime'))
// //       )
// //     """);

// //     // 17. NOTIFICATION_LOGS
// //     await db.execute("""
// //       CREATE TABLE notification_logs (
// //         id INTEGER PRIMARY KEY AUTOINCREMENT,
// //         type TEXT NOT NULL CHECK (type IN ('low_stock','out_of_stock','backup_failed','closing_reminder')),
// //         ref_id INTEGER,
// //         is_read INTEGER NOT NULL DEFAULT 0,
// //         created_at TEXT DEFAULT (datetime('now','localtime')),
// //         FOREIGN KEY (ref_id) REFERENCES products (id) ON DELETE CASCADE
// //       )
// //     """);
// //     await db.execute(
// //       "CREATE INDEX idx_notif_type ON notification_logs (type);",
// //     );
// //     await db.execute(
// //       "CREATE INDEX idx_notif_ref ON notification_logs (ref_id);",
// //     );

// //     // ==========================================
// //     // CREATE VIEWS
// //     // ==========================================
// //     // await db.execute("""
// //     //   CREATE VIEW product_stock AS
// //     //   SELECT p.id, p.name, p.barcode, p.sell_price, p.unit, p.type, p.category_id, p.is_active,
// //     //          COALESCE(SUM(sb.qty_remaining), 0) AS stock_qty,
// //     //          COUNT(CASE WHEN sb.qty_remaining > 0 THEN 1 END) AS active_batch_count
// //     //   FROM products p
// //     //   LEFT JOIN stock_batches sb ON sb.product_id = p.id
// //     //   WHERE p.is_active = 1
// //     //   GROUP BY p.id;
// //     // """);
// //     await db.execute("""
// //       CREATE VIEW product_stock AS
// //       SELECT p.id, p.name, p.barcode, p.sell_price, p.unit, p.type, p.category_id, p.is_active,
// //             COALESCE(SUM(sb.qty_remaining), 0) AS stock_qty,
// //             COUNT(CASE WHEN sb.qty_remaining > 0 THEN 1 END) AS active_batch_count,

// //             -- 💡 KUNCI AKURASI: Ambtil rasio sisa batch FIFO yang sedang berjalan saat ini
// //             COALESCE(
// //               (SELECT (sb2.qty_remaining * 1.0 / sb2.qty_initial)
// //                 FROM stock_batches sb2
// //                 WHERE sb2.product_id = p.id AND sb2.qty_remaining > 0
// //                 ORDER BY sb2.id ASC LIMIT 1), 1.0
// //             ) AS top_batch_ratio

// //       FROM products p
// //       LEFT JOIN stock_batches sb ON sb.product_id = p.id
// //       WHERE p.is_active = 1
// //       GROUP BY p.id;
// //     """);

// //     // Jalankan seeding data dummy otomatis untuk fase development
// //     await _seedDatabase(db);
// //   }

// //   // ==========================================
// //   // SEED DATA METHOD (DEVELOPMENT PREPOPULATE)
// //   // ==========================================
// //   Future _seedDatabase(Database db) async {
// //     // Seed App Settings
// //     final List<Map<String, String>> settings = [
// //       {
// //         'key': 'store_name',
// //         'value': 'Padeharang Copy Center',
// //         'note': 'Nama toko — muncul di struk',
// //       },
// //       {
// //         'key': 'store_address',
// //         'value': 'Jl. Contoh No. 1 Pontianak',
// //         'note': 'Alamat toko',
// //       },
// //       {
// //         'key': 'store_phone',
// //         'value': '0812-xxxx-xxxx',
// //         'note': 'Nomor telepon toko',
// //       },
// //       {'key': 'store_logo_path', 'value': '', 'note': 'Path logo toko lokal'},
// //       {'key': 'db_version', 'value': '2', 'note': 'Versi skema database'},
// //       {'key': 'currency_symbol', 'value': 'Rp', 'note': 'Simbol mata uang'},
// //       {
// //         'key': 'date_format',
// //         'value': 'DD MMM YYYY',
// //         'note': 'Format tanggal tampilan',
// //       },
// //       {'key': 'time_format', 'value': '24h', 'note': '12h atau 24h'},
// //       {
// //         'key': 'low_stock_threshold',
// //         'value': '5',
// //         'note': 'Batas minimum stok sebelum notif low stock',
// //       },
// //       {'key': 'app_lock_enabled', 'value': '0', 'note': '1 = app lock aktif'},
// //       {
// //         'key': 'app_lock_timeout_mins',
// //         'value': '15',
// //         'note': 'Durasi timeout sebelum app terkunci otomatis',
// //       },
// //       {
// //         'key': 'backup_frequency',
// //         'value': '2',
// //         'note': 'Jumlah backup per hari',
// //       },
// //       {
// //         'key': 'backup_time_1',
// //         'value': '08:00',
// //         'note': 'Jadwal backup pertama',
// //       },
// //       {'key': 'backup_time_2', 'value': '20:00', 'note': 'Jadwal backup kedua'},
// //       {
// //         'key': 'notif_low_stock',
// //         'value': '1',
// //         'note': '1 = notifikasi stok rendah aktif',
// //       },
// //       {
// //         'key': 'notif_out_of_stock',
// //         'value': '1',
// //         'note': '1 = notifikasi stok habis aktif',
// //       },
// //       {
// //         'key': 'notif_backup_failed',
// //         'value': '1',
// //         'note': '1 = notifikasi backup gagal aktif',
// //       },
// //       {
// //         'key': 'notif_closing_reminder',
// //         'value': '1',
// //         'note': '1 = reminder tutup buku aktif',
// //       },
// //       {
// //         'key': 'notif_closing_time',
// //         'value': '20:00',
// //         'note': 'Jam notifikasi reminder tutup buku muncul',
// //       },
// //       {
// //         'key': 'show_period_comparison',
// //         'value': '1',
// //         'note': '1 = tampilkan perbandingan periode di laporan',
// //       },
// //       {
// //         'key': 'google_account_email',
// //         'value': '',
// //         'note': 'Email akun Google yang terhubung',
// //       },
// //       {'key': 'google_account_name', 'value': '', 'note': 'Nama akun Google'},
// //     ];
// //     for (var s in settings) {
// //       await db.insert('app_settings', s);
// //     }

// //     // Seed Categories
// //     final List<String> categories = [
// //       'Umum',
// //       'Makanan & Minuman',
// //       'ATK',
// //       'Sembako',
// //       'Kebersihan',
// //       'Layanan Jasa',
// //       'Lainnya',
// //     ];
// //     for (int i = 0; i < categories.length; i++) {
// //       await db.insert('categories', {
// //         'id': i + 1,
// //         'name': categories[i],
// //         'created_at': '2026-01-01 00:00:00',
// //         'updated_at': '2026-01-01 00:00:00',
// //       });
// //     }

// //     // Seed Products
// //     final List<Map<String, dynamic>> products = [
// //       {
// //         'id': 1,
// //         'name': 'Indomie Goreng',
// //         'category_id': 2,
// //         'type': 'physical',
// //         'sell_price': 3500.0,
// //         'unit': 'pcs',
// //         'barcode': '8999999045055',
// //         'is_active': 1,
// //         'is_prepopulated': 1,
// //         'manufacturer': 'PT Indofood',
// //         'created_at': '2026-05-01 08:00:00',
// //         'updated_at': '2026-05-01 08:00:00',
// //       },
// //       {
// //         'id': 2,
// //         'name': 'Aqua 600ml',
// //         'category_id': 2,
// //         'type': 'physical',
// //         'sell_price': 4000.0,
// //         'unit': 'pcs',
// //         'barcode': '8993560151074',
// //         'is_active': 1,
// //         'is_prepopulated': 1,
// //         'manufacturer': 'PT Danone',
// //         'created_at': '2026-05-01 08:00:00',
// //         'updated_at': '2026-05-01 08:00:00',
// //       },
// //       {
// //         'id': 3,
// //         'name': 'Beras 1kg',
// //         'category_id': 4,
// //         'type': 'physical',
// //         'sell_price': 15000.0,
// //         'unit': 'kg',
// //         'barcode': '8999999112233',
// //         'is_active': 1,
// //         'is_prepopulated': 1,
// //         'manufacturer': 'Umum',
// //         'created_at': '2026-05-01 08:00:00',
// //         'updated_at': '2026-05-01 08:00:00',
// //       },
// //       {
// //         'id': 4,
// //         'name': 'Pulpen Pilot G-1',
// //         'category_id': 3,
// //         'type': 'physical',
// //         'sell_price': 7000.0,
// //         'unit': 'pcs',
// //         'barcode': '8997123456789',
// //         'is_active': 1,
// //         'is_prepopulated': 1,
// //         'manufacturer': 'Pilot',
// //         'created_at': '2026-05-01 08:00:00',
// //         'updated_at': '2026-05-01 08:00:00',
// //       },
// //       {
// //         'id': 5,
// //         'name': 'Sabun Lifebuoy',
// //         'category_id': 5,
// //         'type': 'physical',
// //         'sell_price': 5500.0,
// //         'unit': 'pcs',
// //         'barcode': '8887777001122',
// //         'is_active': 1,
// //         'is_prepopulated': 1,
// //         'manufacturer': 'PT Unilever',
// //         'created_at': '2026-05-01 08:00:00',
// //         'updated_at': '2026-05-01 08:00:00',
// //       },
// //       {
// //         'id': 6,
// //         'name': 'Fotokopi A4 Hitam Putih',
// //         'category_id': 6,
// //         'type': 'service',
// //         'sell_price': 500.0,
// //         'unit': 'lembar',
// //         'barcode': null,
// //         'is_active': 1,
// //         'is_prepopulated': 0,
// //         'manufacturer': null,
// //         'created_at': '2026-05-01 08:00:00',
// //         'updated_at': '2026-05-01 08:00:00',
// //       },
// //       {
// //         'id': 7,
// //         'name': 'Jilid Spiral A4',
// //         'category_id': 6,
// //         'type': 'service',
// //         'sell_price': 5000.0,
// //         'unit': 'buah',
// //         'barcode': null,
// //         'is_active': 1,
// //         'is_prepopulated': 0,
// //         'manufacturer': null,
// //         'created_at': '2026-05-01 08:00:00',
// //         'updated_at': '2026-05-01 08:00:00',
// //       },
// //       {
// //         'id': 8,
// //         'name': 'Laminating A4',
// //         'category_id': 6,
// //         'type': 'service',
// //         'sell_price': 3000.0,
// //         'unit': 'lembar',
// //         'barcode': null,
// //         'is_active': 1,
// //         'is_prepopulated': 0,
// //         'manufacturer': null,
// //         'created_at': '2026-05-01 08:00:00',
// //         'updated_at': '2026-05-01 08:00:00',
// //       },
// //     ];
// //     for (var p in products) {
// //       await db.insert('products', p);
// //     }

// //     // Seed Stock Batches
// //     final List<Map<String, dynamic>> batches = [
// //       {
// //         'id': 1,
// //         'product_id': 1,
// //         'purchase_price': 2500.0,
// //         'qty_initial': 50.0,
// //         'qty_remaining': 40.0,
// //         'barcode_at_batch': '8999999045055',
// //         'received_at': '2026-05-01 08:00:00',
// //         'note': 'Batch awal',
// //         'created_at': '2026-05-01 08:00:00',
// //         'updated_at': '2026-05-29 10:00:00',
// //       },
// //       {
// //         'id': 2,
// //         'product_id': 1,
// //         'purchase_price': 2800.0,
// //         'qty_initial': 18.0,
// //         'qty_remaining': 18.0,
// //         'barcode_at_batch': '8999999045055',
// //         'received_at': '2026-05-15 08:00:00',
// //         'note': 'Restock 15 Mei',
// //         'created_at': '2026-05-15 08:00:00',
// //         'updated_at': '2026-05-15 08:00:00',
// //       },
// //       {
// //         'id': 3,
// //         'product_id': 1,
// //         'purchase_price': 2800.0,
// //         'qty_initial': 10.0,
// //         'qty_remaining': 10.0,
// //         'barcode_at_batch': '8999999045062',
// //         'received_at': '2026-05-28 08:00:00',
// //         'note': 'Varian baru 75g',
// //         'created_at': '2026-05-28 08:00:00',
// //         'updated_at': '2026-05-28 08:00:00',
// //       },
// //       {
// //         'id': 4,
// //         'product_id': 2,
// //         'purchase_price': 3000.0,
// //         'qty_initial': 24.0,
// //         'qty_remaining': 4.0,
// //         'barcode_at_batch': '8993560151074',
// //         'received_at': '2026-05-05 08:00:00',
// //         'note': 'Batch awal',
// //         'created_at': '2026-05-05 08:00:00',
// //         'updated_at': '2026-05-29 09:00:00',
// //       },
// //       {
// //         'id': 5,
// //         'product_id': 3,
// //         'purchase_price': 12000.0,
// //         'qty_initial': 100.0,
// //         'qty_remaining': 0.0,
// //         'barcode_at_batch': '8999999112233',
// //         'received_at': '2026-05-01 08:00:00',
// //         'note': 'Batch awal',
// //         'created_at': '2026-05-01 08:00:00',
// //         'updated_at': '2026-05-20 10:00:00',
// //       },
// //       {
// //         'id': 6,
// //         'product_id': 4,
// //         'purchase_price': 5000.0,
// //         'qty_initial': 30.0,
// //         'qty_remaining': 30.0,
// //         'barcode_at_batch': '8997123456789',
// //         'received_at': '2026-05-01 08:00:00',
// //         'note': 'Batch awal',
// //         'created_at': '2026-05-01 08:00:00',
// //         'updated_at': '2026-05-01 08:00:00',
// //       },
// //       {
// //         'id': 7,
// //         'product_id': 5,
// //         'purchase_price': 4000.0,
// //         'qty_initial': 36.0,
// //         'qty_remaining': 17.0,
// //         'barcode_at_batch': '8887777001122',
// //         'received_at': '2026-05-01 08:00:00',
// //         'note': 'Batch awal',
// //         'created_at': '2026-05-01 08:00:00',
// //         'updated_at': '2026-05-25 14:00:00',
// //       },
// //     ];
// //     for (var b in batches) {
// //       await db.insert('stock_batches', b);
// //     }

// //     // Seed Transactions
// //     final List<Map<String, dynamic>> txs = [
// //       {
// //         'id': 1,
// //         'invoice_number': 'TRX-20260529-001',
// //         'total_amount': 16500.0,
// //         'amount_paid': 20000.0,
// //         'change_amount': 3500.0,
// //         'total_hpp': 11000.0,
// //         'gross_profit': 5500.0,
// //         'status': 'completed',
// //         'created_at': '2026-05-29 09:10:00',
// //         'updated_at': '2026-05-29 09:10:00',
// //       },
// //       {
// //         'id': 2,
// //         'invoice_number': 'TRX-20260529-002',
// //         'total_amount': 37000.0,
// //         'amount_paid': 40000.0,
// //         'change_amount': 3000.0,
// //         'total_hpp': 24500.0,
// //         'gross_profit': 12500.0,
// //         'status': 'completed',
// //         'created_at': '2026-05-29 10:25:00',
// //         'updated_at': '2026-05-29 10:25:00',
// //       },
// //       {
// //         'id': 3,
// //         'invoice_number': 'TRX-20260529-003',
// //         'total_amount': 12000.0,
// //         'amount_paid': 15000.0,
// //         'change_amount': 3000.0,
// //         'total_hpp': 9000.0,
// //         'gross_profit': 3000.0,
// //         'status': 'voided',
// //         'created_at': '2026-05-29 11:00:00',
// //         'updated_at': '2026-05-29 11:05:00',
// //       },
// //     ];
// //     for (var t in txs) {
// //       await db.insert('transactions', t);
// //     }

// //     // Seed Transaction Items
// //     final List<Map<String, dynamic>> txItems = [
// //       {
// //         'id': 1,
// //         'transaction_id': 1,
// //         'product_id': 1,
// //         'product_name': 'Indomie Goreng',
// //         'product_type': 'physical',
// //         'sell_price': 3500.0,
// //         'hpp_per_unit': 2500.0,
// //         'qty': 2.0,
// //         'subtotal': 7000.0,
// //         'total_hpp': 5000.0,
// //         'created_at': '2026-05-29 09:10:00',
// //       },
// //       {
// //         'id': 2,
// //         'transaction_id': 1,
// //         'product_id': 2,
// //         'product_name': 'Aqua 600ml',
// //         'product_type': 'physical',
// //         'sell_price': 4000.0,
// //         'hpp_per_unit': 3000.0,
// //         'qty': 1.0,
// //         'subtotal': 4000.0,
// //         'total_hpp': 3000.0,
// //         'created_at': '2026-05-29 09:10:00',
// //       },
// //       {
// //         'id': 3,
// //         'transaction_id': 1,
// //         'product_id': 6,
// //         'product_name': 'Fotokopi A4 Hitam Putih',
// //         'product_type': 'service',
// //         'sell_price': 500.0,
// //         'hpp_per_unit': 0.0,
// //         'qty': 11.0,
// //         'subtotal': 5500.0,
// //         'total_hpp': 0.0,
// //         'created_at': '2026-05-29 09:10:00',
// //       },
// //       {
// //         'id': 4,
// //         'transaction_id': 2,
// //         'product_id': 1,
// //         'product_name': 'Indomie Goreng',
// //         'product_type': 'physical',
// //         'sell_price': 3500.0,
// //         'hpp_per_unit': 2500.0,
// //         'qty': 3.0,
// //         'subtotal': 10500.0,
// //         'total_hpp': 7500.0,
// //         'created_at': '2026-05-29 10:25:00',
// //       },
// //       {
// //         'id': 5,
// //         'transaction_id': 2,
// //         'product_id': 5,
// //         'product_name': 'Sabun Lifebuoy',
// //         'product_type': 'physical',
// //         'sell_price': 5500.0,
// //         'hpp_per_unit': 4000.0,
// //         'qty': 3.0,
// //         'subtotal': 16500.0,
// //         'total_hpp': 12000.0,
// //         'created_at': '2026-05-29 10:25:00',
// //       },
// //       {
// //         'id': 6,
// //         'transaction_id': 2,
// //         'product_id': 8,
// //         'product_name': 'Laminating A4',
// //         'product_type': 'service',
// //         'sell_price': 3000.0,
// //         'hpp_per_unit': 0.0,
// //         'qty': 2.0,
// //         'subtotal': 6000.0,
// //         'total_hpp': 0.0,
// //         'created_at': '2026-05-29 10:25:00',
// //       },
// //       {
// //         'id': 7,
// //         'transaction_id': 2,
// //         'product_id': 7,
// //         'product_name': 'Jilid Spiral A4',
// //         'product_type': 'service',
// //         'sell_price': 5000.0,
// //         'hpp_per_unit': 0.0,
// //         'qty': 1.0,
// //         'subtotal': 5000.0,
// //         'total_hpp': 0.0,
// //         'created_at': '2026-05-29 10:25:00',
// //       },
// //       {
// //         'id': 8,
// //         'transaction_id': 3,
// //         'product_id': 2,
// //         'product_name': 'Aqua 600ml',
// //         'product_type': 'physical',
// //         'sell_price': 4000.0,
// //         'hpp_per_unit': 3000.0,
// //         'qty': 3.0,
// //         'subtotal': 12000.0,
// //         'total_hpp': 9000.0,
// //         'created_at': '2026-05-29 11:00:00',
// //       },
// //     ];
// //     for (var ti in txItems) {
// //       await db.insert('transaction_items', ti);
// //     }

// //     // Seed Stock Deductions
// //     final List<Map<String, dynamic>> deductions = [
// //       {
// //         'id': 1,
// //         'transaction_item_id': 1,
// //         'batch_id': 1,
// //         'qty_deducted': 2.0,
// //         'hpp_per_unit': 2500.0,
// //         'created_at': '2026-05-29 09:10:00',
// //       },
// //       {
// //         'id': 2,
// //         'transaction_item_id': 2,
// //         'batch_id': 4,
// //         'qty_deducted': 1.0,
// //         'hpp_per_unit': 3000.0,
// //         'created_at': '2026-05-29 09:10:00',
// //       },
// //       {
// //         'id': 3,
// //         'transaction_item_id': 4,
// //         'batch_id': 1,
// //         'qty_deducted': 3.0,
// //         'hpp_per_unit': 2500.0,
// //         'created_at': '2026-05-29 10:25:00',
// //       },
// //       {
// //         'id': 4,
// //         'transaction_item_id': 5,
// //         'batch_id': 7,
// //         'qty_deducted': 3.0,
// //         'hpp_per_unit': 4000.0,
// //         'created_at': '2026-05-29 10:25:00',
// //       },
// //       {
// //         'id': 5,
// //         'transaction_item_id': 8,
// //         'batch_id': 4,
// //         'qty_deducted': 3.0,
// //         'hpp_per_unit': 3000.0,
// //         'created_at': '2026-05-29 11:00:00',
// //       },
// //     ];
// //     for (var sd in deductions) {
// //       await db.insert('stock_deductions', sd);
// //     }

// //     // Seed Audit Sessions
// //     await db.insert('audit_sessions', {
// //       'id': 1,
// //       'started_at': '2026-05-29 10:45:00',
// //       'finished_at': '2026-05-29 11:30:00',
// //       'status': 'completed',
// //       'total_products': 5,
// //       'total_checked': 5,
// //       'total_skipped': 0,
// //       'total_discrepancy': 2,
// //       'total_loss_value': 21000.0,
// //       'created_at': '2026-05-29 10:45:00',
// //     });

// //     // Seed Loss Logs
// //     final List<Map<String, dynamic>> losses = [
// //       {
// //         'id': 1,
// //         'product_id': 5,
// //         'batch_id': 7,
// //         'loss_type': 'expired',
// //         'qty_lost': 3.0,
// //         'modal_per_unit': 4000.0,
// //         'total_loss': 12000.0,
// //         'incident_date': '2026-05-25 00:00:00',
// //         'note': 'Ditemukan kedaluwarsa saat cek stok',
// //         'source': 'manual',
// //         'audit_id': null,
// //         'created_at': '2026-05-25 14:00:00',
// //       },
// //       {
// //         'id': 2,
// //         'product_id': 2,
// //         'batch_id': 4,
// //         'loss_type': 'stolen',
// //         'qty_lost': 3.0,
// //         'modal_per_unit': 3000.0,
// //         'total_loss': 9000.0,
// //         'incident_date': '2026-05-29 00:00:00',
// //         'note': 'Ditemukan kurang saat audit fisik',
// //         'source': 'audit',
// //         'audit_id': 1,
// //         'created_at': '2026-05-29 11:30:00',
// //       },
// //     ];
// //     for (var l in losses) {
// //       await db.insert('loss_logs', l);
// //     }

// //     // Seed Correction Logs
// //     await db.insert('correction_logs', {
// //       'id': 1,
// //       'batch_id': 1,
// //       'product_id': 1,
// //       'qty_before': 22.0,
// //       'qty_after': 20.0,
// //       'qty_diff': -2.0,
// //       'reason': 'Salah hitung saat input restock awal',
// //       'created_at': '2026-05-05 14:22:00',
// //     });

// //     // Seed Audit Items
// //     final List<Map<String, dynamic>> auditItems = [
// //       {
// //         'id': 1,
// //         'audit_id': 1,
// //         'product_id': 1,
// //         'qty_system': 23.0,
// //         'qty_physical': 23.0,
// //         'qty_diff': 0.0,
// //         'status': 'checked',
// //         'discrepancy_cause': null,
// //         'resolved': 1,
// //         'created_at': '2026-05-29 10:50:00',
// //       },
// //       {
// //         'id': 2,
// //         'audit_id': 1,
// //         'product_id': 2,
// //         'qty_system': 20.0,
// //         'qty_physical': 17.0,
// //         'qty_diff': -3.0,
// //         'status': 'checked',
// //         'discrepancy_cause': 'stolen',
// //         'resolved': 1,
// //         'created_at': '2026-05-29 11:00:00',
// //       },
// //       {
// //         'id': 3,
// //         'audit_id': 1,
// //         'product_id': 3,
// //         'qty_system': 0.0,
// //         'qty_physical': 0.0,
// //         'qty_diff': 0.0,
// //         'status': 'checked',
// //         'discrepancy_cause': null,
// //         'resolved': 1,
// //         'created_at': '2026-05-29 11:05:00',
// //       },
// //       {
// //         'id': 4,
// //         'audit_id': 1,
// //         'product_id': 4,
// //         'qty_system': 30.0,
// //         'qty_physical': 30.0,
// //         'qty_diff': 0.0,
// //         'status': 'checked',
// //         'discrepancy_cause': null,
// //         'resolved': 1,
// //         'created_at': '2026-05-29 11:10:00',
// //       },
// //       {
// //         'id': 5,
// //         'audit_id': 1,
// //         'product_id': 5,
// //         'qty_system': 17.0,
// //         'qty_physical': 17.0,
// //         'qty_diff': 0.0,
// //         'status': 'checked',
// //         'discrepancy_cause': null,
// //         'resolved': 1,
// //         'created_at': '2026-05-29 11:15:00',
// //       },
// //     ];
// //     for (var ai in auditItems) {
// //       await db.insert('audit_items', ai);
// //     }

// //     // Seed Backup Logs
// //     final List<Map<String, dynamic>> backups = [
// //       {
// //         'id': 1,
// //         'type': 'google_drive',
// //         'trigger': 'auto',
// //         'status': 'success',
// //         'file_ref': 'drive_file_id_abc123',
// //         'file_size': 204800,
// //         'created_at': '2026-05-29 08:00:00',
// //       },
// //       {
// //         'id': 2,
// //         'type': 'google_drive',
// //         'trigger': 'auto',
// //         'status': 'failed',
// //         'file_ref': null,
// //         'file_size': null,
// //         'created_at': '2026-05-28 08:00:00',
// //       },
// //       {
// //         'id': 3,
// //         'type': 'google_drive',
// //         'trigger': 'manual',
// //         'status': 'success',
// //         'file_ref': 'drive_file_id_def456',
// //         'file_size': 204800,
// //         'created_at': '2026-05-27 14:30:00',
// //       },
// //     ];
// //     for (var bk in backups) {
// //       await db.insert('backup_logs', bk);
// //     }

// //     // Seed Security Logs
// //     final List<Map<String, dynamic>> security = [
// //       {
// //         'id': 1,
// //         'event_type': 'unlock_success',
// //         'method': 'biometric',
// //         'created_at': '2026-05-29 08:30:00',
// //       },
// //       {
// //         'id': 2,
// //         'event_type': 'unlock_failed',
// //         'method': 'pin',
// //         'created_at': '2026-05-29 08:31:00',
// //       },
// //       {
// //         'id': 3,
// //         'event_type': 'unlock_success',
// //         'method': 'pin',
// //         'created_at': '2026-05-29 08:31:30',
// //       },
// //       {
// //         'id': 4,
// //         'event_type': 'timeout_locked',
// //         'method': null,
// //         'created_at': '2026-05-29 12:00:00',
// //       },
// //       {
// //         'id': 5,
// //         'event_type': 'unlock_success',
// //         'method': 'biometric',
// //         'created_at': '2026-05-29 12:01:00',
// //       },
// //     ];
// //     for (var sec in security) {
// //       await db.insert('security_logs', sec);
// //     }

// //     // Seed Notification Logs
// //     final List<Map<String, dynamic>> notifications = [
// //       {
// //         'id': 1,
// //         'type': 'low_stock',
// //         'ref_id': 2,
// //         'is_read': 1,
// //         'created_at': '2026-05-29 09:00:00',
// //       },
// //       {
// //         'id': 2,
// //         'type': 'out_of_stock',
// //         'ref_id': 3,
// //         'is_read': 0,
// //         'created_at': '2026-05-20 10:00:00',
// //       },
// //       {
// //         'id': 3,
// //         'type': 'backup_failed',
// //         'ref_id': null,
// //         'is_read': 1,
// //         'created_at': '2026-05-28 08:05:00',
// //       },
// //       {
// //         'id': 4,
// //         'type': 'closing_reminder',
// //         'ref_id': null,
// //         'is_read': 0,
// //         'created_at': '2026-05-29 20:00:00',
// //       },
// //     ];
// //     for (var n in notifications) {
// //       await db.insert('notification_logs', n);
// //     }
// //   }

// //   // ==========================================
// //   // BASIC DEVELOPMENT DATA HELPERS / QUERIES
// //   // ==========================================

// //   // Mendapatkan semua produk lewat SQL View (Sudah termasuk total stok & batch count)
// //   Future<List<Map<String, dynamic>>> getProductStockCatalog() async {
// //     final db = await instance.database;
// //     return await db.query('product_stock');
// //   }

// //   // Ambil Transaksi Harian untuk Tab Laporan Harian / Kemarin
// //   Future<List<Map<String, dynamic>>> getDailyTransactions(
// //     String dateString,
// //   ) async {
// //     final db = await instance.database;
// //     // Mencari baris transaksi berdasarkan substring tanggal: 'YYYY-MM-DD'
// //     return await db.rawQuery(
// //       """
// //       SELECT id, invoice_number, total_amount, total_hpp, gross_profit, status,
// //              strftime('%H:%M', created_at) as time_only
// //       FROM transactions
// //       WHERE created_at LIKE ?
// //       ORDER BY created_at DESC
// //     """,
// //       ['$dateString%'],
// //     );
// //   }

// //   // Mendapatkan Top Produk Berdasarkan Rentang Waktu (Untuk Laporan Bulanan/Tahunan)
// //   Future<List<Map<String, dynamic>>> getTopProducts(
// //     String startDate,
// //     String endDate,
// //   ) async {
// //     final db = await instance.database;
// //     return await db.rawQuery(
// //       """
// //       SELECT product_name as name,
// //              SUM(qty) || ' ' || (SELECT unit FROM products WHERE id = ti.product_id) as qty,
// //              'Rp ' || SUM(subtotal) as total
// //       FROM transaction_items ti
// //       WHERE created_at BETWEEN ? AND ?
// //       GROUP BY product_id
// //       ORDER BY SUM(subtotal) DESC
// //       LIMIT 3
// //     """,
// //       [startDate, endDate],
// //     );
// //   }

// //   Future<void> simpanTransaksiCepat(double totalNominal) async {
// //     final db = await instance.database;

// //     await db.transaction((txn) async {
// //       final now = DateTime.now();
// //       final invoiceNumber =
// //           "TRX-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}";

// //       // 1. Insert Header Transaksi
// //       // Karena ini transaksi cepat (kalkulator), HPP = 0, Gross Profit = Full Nominal
// //       int transactionId = await txn.insert('transactions', {
// //         'invoice_number': invoiceNumber,
// //         'total_amount': totalNominal,
// //         'amount_paid': totalNominal,
// //         'change_amount': 0.0,
// //         'total_hpp': 0.0, // Wajib di V2
// //         'gross_profit': totalNominal, // Wajib di V2
// //         'status': 'completed',
// //         // 'cashier_device': 'HP Kasir Utama', // Hapus ini, tidak ada di DBML V2
// //       });

// //       // 2. Insert Item Bayangan (Karena di V2 tidak boleh ada trx tanpa item)
// //       await txn.insert('transaction_items', {
// //         'transaction_id': transactionId,
// //         'product_id': null, // Boleh null untuk item custom/cepat
// //         'product_name': 'Manual / Transaksi Cepat',
// //         'product_type': 'service', // Dianggap jasa agar tidak motong stok
// //         'sell_price': totalNominal,
// //         'hpp_per_unit': 0.0,
// //         'qty': 1.0,
// //         'subtotal': totalNominal,
// //         'total_hpp': 0.0,
// //       });

// //       print("✅ Transaksi Cepat $invoiceNumber berhasil disimpan");
// //     });
// //   }

// //   // ====================================================
// //   // AREA FUNGSI TRANSAKSI LENGKAP (DISESUAIKAN V2)
// //   // ====================================================

// //   Future<void> simpanTransaksiLengkap(
// //     double totalNominal,
// //     List<Map<String, dynamic>> keranjang,
// //   ) async {
// //     final db = await instance.database;

// //     await db.transaction((txn) async {
// //       final now = DateTime.now();
// //       final invoiceNumber =
// //           "TRX-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}";

// //       // Hitung Total HPP dari seluruh isi keranjang
// //       double totalHppSemuaItem = 0.0;
// //       for (var item in keranjang) {
// //         // Asumsikan data dari UI sudah menyediakan total_hpp per item.
// //         // Jika belum, default ke 0.0
// //         double hppItem = item['total_hpp'] ?? 0.0;
// //         totalHppSemuaItem += hppItem;
// //       }

// //       double grossProfit = totalNominal - totalHppSemuaItem;

// //       // 1. Simpan ke tabel induk (transactions) - Sesuai Skema V2
// //       int transactionId = await txn.insert('transactions', {
// //         'invoice_number': invoiceNumber,
// //         'total_amount': totalNominal,
// //         'amount_paid': totalNominal,
// //         'change_amount': 0.0,
// //         'total_hpp': totalHppSemuaItem,
// //         'gross_profit': grossProfit,
// //         'status': 'completed',
// //       });

// //       // 2. Looping keranjang
// //       for (var item in keranjang) {
// //         await txn.insert('transaction_items', {
// //           'transaction_id': transactionId,
// //           'product_id': item['product_id'],
// //           'product_name': item['product_name'],
// //           'product_type': item['product_type'] ?? 'physical', // Wajib di V2
// //           'sell_price': item['sell_price'],
// //           'hpp_per_unit': item['hpp_per_unit'] ?? 0.0, // Wajib di V2
// //           'qty': item['qty'],
// //           'subtotal': item['subtotal'],
// //           'total_hpp': item['total_hpp'] ?? 0.0, // Wajib di V2
// //         });

// //         // Catatan: Untuk implementasi nyata nanti, kamu harus menambah logika
// //         // insert ke tabel 'stock_deductions' dan update 'stock_batches'
// //         // menggunakan prinsip FIFO di dalam loop ini.
// //       }

// //       print(
// //         "✅ Transaksi $invoiceNumber dan ${keranjang.length} item berhasil disimpan!",
// //       );
// //     });
// //   }

// //   // ====================================================
// //   // AREA DEBUGGING (Hanya untuk testing)
// //   // ====================================================

// //   Future<void> cekIsiTabelTransaksi() async {
// //     final db = await instance.database;
// //     final now = DateTime.now();

// //     // Format string tanggal untuk filter SQLite (YYYY-MM-DD)
// //     final stringHariIni =
// //         "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
// //     // Format string bulan untuk filter SQLite (YYYY-MM)
// //     final stringBulanIni =
// //         "${now.year}-${now.month.toString().padLeft(2, '0')}";

// //     print(
// //       "\n========================================================================",
// //     );
// //     print("🔬 DATABASE DEBUGGER REPORT — DIJALANKAN PADA: ${now.toLocal()}");
// //     print(
// //       "========================================================================",
// //     );

// //     // ==========================================
// //     // 1. SEMUA DATA TRANSAKSI DI DATABASE
// //     // ==========================================
// //     final List<Map<String, dynamic>> transaksiAll = await db.query(
// //       'transactions',
// //       orderBy: 'created_at DESC',
// //     );
// //     print("📋 TOTAL DATA TRANSACTIONS DI DB: ${transaksiAll.length} data");
// //     for (var row in transaksiAll) {
// //       print(
// //         "   • [ID: ${row['id']}] Nota: ${row['invoice_number']} | Total: Rp ${row['total_amount']} | Untung: Rp ${row['gross_profit']} | Status: ${row['status']} | Tgl: ${row['created_at']}",
// //       );
// //     }

// //     print(
// //       "\n------------------------------------------------------------------------",
// //     );

// //     // ==========================================
// //     // 2. TRANSAKSI KHUSUS HARI INI
// //     // ==========================================
// //     final List<Map<String, dynamic>> transaksiHariIni = await db.rawQuery(
// //       '''
// //       SELECT * FROM transactions
// //       WHERE strftime('%Y-%m-%d', created_at) = ?
// //       ORDER BY created_at DESC
// //     ''',
// //       [stringHariIni],
// //     );

// //     print(
// //       "📅 TRANSAKSI HARI INI ($stringHariIni): ${transaksiHariIni.length} data",
// //     );
// //     if (transaksiHariIni.isEmpty) {
// //       print("   (Belum ada transaksi masuk hari ini)");
// //     } else {
// //       double totalOmzetHariIni = 0;
// //       for (var row in transaksiHariIni) {
// //         if (row['status'] == 'completed') {
// //           totalOmzetHariIni += (row['total_amount'] as num).toDouble();
// //         }
// //         print(
// //           "   • Nota: ${row['invoice_number']} | Jam: ${row['created_at'].toString().substring(11, 16)} | Total: Rp ${row['total_amount']} | [${row['status'].toString().toUpperCase()}]",
// //         );
// //       }
// //       print("   ➔ Total Omzet Valid Hari Ini: Rp $totalOmzetHariIni");
// //     }

// //     print(
// //       "\n------------------------------------------------------------------------",
// //     );

// //     // ==========================================
// //     // 3. RINGKASAN BULAN INI (MONTHLY METRICS)
// //     // ==========================================
// //     final List<Map<String, dynamic>> summaryBulanIni = await db.rawQuery(
// //       '''
// //       SELECT
// //         COUNT(*) as total_trx,
// //         COALESCE(SUM(total_amount), 0) as total_omzet,
// //         COALESCE(SUM(gross_profit), 0) as total_untung
// //       FROM transactions
// //       WHERE strftime('%Y-%m', created_at) = ? AND status = 'completed'
// //     ''',
// //       [stringBulanIni],
// //     );

// //     final int trxBulan = summaryBulanIni.first['total_trx'] as int? ?? 0;
// //     final double omzetBulan =
// //         (summaryBulanIni.first['total_omzet'] as num?)?.toDouble() ?? 0.0;
// //     final double untungBulan =
// //         (summaryBulanIni.first['total_untung'] as num?)?.toDouble() ?? 0.0;

// //     print("📊 RINGKASAN BULAN INI ($stringBulanIni):");
// //     print("   • Jumlah Transaksi Sukses : $trxBulan kali");
// //     print("   • Total Omzet Kotor        : Rp $omzetBulan");
// //     print("   • Estimasi Laba Kotor      : Rp $untungBulan");

// //     print(
// //       "\n------------------------------------------------------------------------",
// //     );

// //     // ==========================================
// //     // 4. DETAIL ITEM YANG TERJUAL
// //     // ==========================================
// //     final List<Map<String, dynamic>> items = await db.query(
// //       'transaction_items',
// //       orderBy: 'transaction_id DESC',
// //     );
// //     print("🛒 TABEL TRANSACTION_ITEMS (${items.length} data terjual):");
// //     for (var row in items) {
// //       print(
// //         "   • [Item ID: ${row['id']}] Di Trx ID: ${row['transaction_id']} ➔ Nama: ${row['product_name']} (${row['qty']} ${row['unit'] ?? 'pcs'}) | Subtotal: Rp ${row['subtotal']}",
// //       );
// //     }

// //     print(
// //       "========================= CEK DATABASE SELESAI =========================\n",
// //     );
// //   }

// //   Future<List<Map<String, dynamic>>> getUnusedFmcgProducts({
// //     String keyword = "",
// //   }) async {
// //     final db = await instance.database;

// //     // Query untuk mencari produk dari database FMCG (is_prepopulated = 1)
// //     // yang BELUM dimasukkan oleh user ke tabel produk aktif.
// //     // Kita asumsikan produk yang sudah dimasukkan user memiliki barcode
// //     // yang sama dengan produk FMCG tersebut.

// //     String sql = """
// //       SELECT * FROM products
// //       WHERE is_prepopulated = 1
// //       AND barcode NOT IN (
// //           SELECT barcode FROM products WHERE is_prepopulated = 0 AND is_active = 1
// //       )
// //     """;

// //     List<dynamic> args = [];

// //     // Tambahkan filter keyword jika user mengetik di pencarian
// //     if (keyword.isNotEmpty) {
// //       sql += " AND (name LIKE ? OR barcode LIKE ?)";
// //       args.add('%$keyword%');
// //       args.add('%$keyword%');
// //     }

// //     sql += " ORDER BY name ASC LIMIT 100";

// //     return await db.rawQuery(sql, args);
// //   }
// // }

// import 'package:flutter/material.dart';
// import 'package:sqflite/sqflite.dart';
// import 'package:path/path.dart';

// class DatabaseHelperNew {
//   static const String _databaseName = "kasir_digital.db";

//   // 🔴 V3: Tambah kolom sell_price (nullable) di stock_batches
//   static const int _databaseVersion = 3;

//   DatabaseHelperNew._privateConstructor();
//   static final DatabaseHelperNew instance =
//       DatabaseHelperNew._privateConstructor();

//   static Database? _database;

//   Future<Database> get database async {
//     if (_database != null) return _database!;
//     _database = await _initDatabase();
//     return _database!;
//   }

//   Future<Database> _initDatabase() async {
//     String path = join(await getDatabasesPath(), _databaseName);
//     return await openDatabase(
//       path,
//       version: _databaseVersion,
//       onCreate: _onCreate,
//       onUpgrade: _onUpgrade,
//       onConfigure: _onConfigure,
//     );
//   }

//   Future _onConfigure(Database db) async {
//     await db.execute('PRAGMA foreign_keys = ON');
//   }

//   // ==========================================
//   // MIGRASI SKEMA: V2 → V3
//   // ==========================================
//   Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
//     if (oldVersion < 3) {
//       // Tambah kolom sell_price (nullable) ke stock_batches
//       //   NULL        → gunakan sell_price dari tabel products (perilaku default)
//       //   ADA NILAI   → override harga jual khusus untuk batch ini
//       await db.execute('''
//         ALTER TABLE stock_batches ADD COLUMN sell_price REAL DEFAULT NULL
//       ''');
//       debugPrint('✅ Migrasi V3: kolom sell_price ditambahkan ke stock_batches');
//     }
//     // Tambah blok if (oldVersion < 4) di sini untuk versi berikutnya
//   }

//   Future _onCreate(Database db, int version) async {
//     // 1. APP_SETTINGS
//     await db.execute("""
//       CREATE TABLE app_settings (
//         key TEXT PRIMARY KEY,
//         value TEXT NOT NULL,
//         note TEXT
//       )
//     """);

//     // 2. CATEGORIES
//     await db.execute("""
//       CREATE TABLE categories (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         name TEXT NOT NULL UNIQUE,
//         created_at TEXT DEFAULT (datetime('now','localtime')),
//         updated_at TEXT DEFAULT (datetime('now','localtime'))
//       )
//     """);

//     // 3. PRODUCTS
//     await db.execute("""
//       CREATE TABLE products (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         name TEXT NOT NULL,
//         category_id INTEGER,
//         type TEXT NOT NULL DEFAULT 'physical' CHECK (type IN ('physical','service')),
//         sell_price REAL NOT NULL DEFAULT 0 CHECK (sell_price >= 0),
//         unit TEXT NOT NULL DEFAULT 'pcs',
//         barcode TEXT UNIQUE,
//         is_active INTEGER NOT NULL DEFAULT 1,
//         is_prepopulated INTEGER NOT NULL DEFAULT 0,
//         manufacturer TEXT,
//         image_path TEXT,
//         created_at TEXT DEFAULT (datetime('now','localtime')),
//         updated_at TEXT DEFAULT (datetime('now','localtime')),
//         FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE SET NULL
//       )
//     """);
//     await db.execute(
//       "CREATE INDEX idx_products_barcode ON products (barcode);",
//     );
//     await db.execute("CREATE INDEX idx_products_name ON products (name);");
//     await db.execute(
//       "CREATE INDEX idx_products_active ON products (is_active);",
//     );
//     await db.execute("CREATE INDEX idx_products_type ON products (type);");

//     // 4. BARCODE_ALIASES
//     await db.execute("""
//       CREATE TABLE barcode_aliases (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         product_id INTEGER NOT NULL,
//         barcode TEXT NOT NULL UNIQUE,
//         note TEXT,
//         is_active INTEGER NOT NULL DEFAULT 1,
//         created_at TEXT DEFAULT (datetime('now','localtime')),
//         FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE
//       )
//     """);
//     await db.execute(
//       "CREATE INDEX idx_barcode_aliases_product ON barcode_aliases (product_id);",
//     );
//     await db.execute(
//       "CREATE INDEX idx_barcode_aliases_barcode ON barcode_aliases (barcode);",
//     );

//     // 5. PRODUCT_NOTES
//     await db.execute("""
//       CREATE TABLE product_notes (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         product_id INTEGER NOT NULL,
//         note TEXT NOT NULL,
//         created_at TEXT DEFAULT (datetime('now','localtime')),
//         updated_at TEXT DEFAULT (datetime('now','localtime')),
//         FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE
//       )
//     """);
//     await db.execute(
//       "CREATE INDEX idx_product_notes_product ON product_notes (product_id);",
//     );

//     // 6. STOCK_BATCHES
//     // 🔴 V3: sell_price (nullable)
//     //   NULL      → pakai sell_price dari tabel products (default)
//     //   ADA NILAI → override harga jual untuk batch ini saja
//     await db.execute("""
//       CREATE TABLE stock_batches (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         product_id INTEGER NOT NULL,
//         purchase_price REAL NOT NULL DEFAULT 0,
//         qty_initial REAL NOT NULL,
//         qty_remaining REAL NOT NULL,
//         sell_price REAL DEFAULT NULL,
//         barcode_at_batch TEXT,
//         received_at TEXT DEFAULT (datetime('now','localtime')),
//         receipt_photo TEXT,
//         note TEXT,
//         created_at TEXT DEFAULT (datetime('now','localtime')),
//         updated_at TEXT DEFAULT (datetime('now','localtime')),
//         FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE
//       )
//     """);
//     await db.execute(
//       "CREATE INDEX idx_stock_batches_product ON stock_batches (product_id);",
//     );
//     await db.execute(
//       "CREATE INDEX idx_stock_batches_fifo ON stock_batches (product_id, received_at);",
//     );

//     // 7. TRANSACTIONS
//     await db.execute("""
//       CREATE TABLE transactions (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         invoice_number TEXT NOT NULL UNIQUE,
//         total_amount REAL NOT NULL DEFAULT 0,
//         amount_paid REAL NOT NULL DEFAULT 0,
//         change_amount REAL NOT NULL DEFAULT 0,
//         total_hpp REAL NOT NULL DEFAULT 0,
//         gross_profit REAL NOT NULL DEFAULT 0,
//         status TEXT NOT NULL DEFAULT 'completed' CHECK (status IN ('completed','voided')),
//         voided_at TEXT,
//         void_reason TEXT,
//         note TEXT,
//         created_at TEXT DEFAULT (datetime('now','localtime')),
//         updated_at TEXT DEFAULT (datetime('now','localtime'))
//       )
//     """);
//     await db.execute(
//       "CREATE INDEX idx_transactions_date ON transactions (created_at);",
//     );
//     await db.execute(
//       "CREATE INDEX idx_transactions_status ON transactions (status);",
//     );
//     await db.execute(
//       "CREATE INDEX idx_transactions_invoice ON transactions (invoice_number);",
//     );

//     // 8. TRANSACTION_ITEMS
//     await db.execute("""
//       CREATE TABLE transaction_items (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         transaction_id INTEGER NOT NULL,
//         product_id INTEGER,
//         product_name TEXT NOT NULL,
//         product_type TEXT NOT NULL CHECK (product_type IN ('physical','service')),
//         sell_price REAL NOT NULL,
//         hpp_per_unit REAL NOT NULL DEFAULT 0,
//         qty REAL NOT NULL,
//         subtotal REAL NOT NULL,
//         total_hpp REAL NOT NULL DEFAULT 0,
//         created_at TEXT DEFAULT (datetime('now','localtime')),
//         FOREIGN KEY (transaction_id) REFERENCES transactions (id) ON DELETE CASCADE,
//         FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE SET NULL
//       )
//     """);
//     await db.execute(
//       "CREATE INDEX idx_tx_items_transaction ON transaction_items (transaction_id);",
//     );
//     await db.execute(
//       "CREATE INDEX idx_tx_items_product ON transaction_items (product_id);",
//     );

//     // 9. STOCK_DEDUCTIONS
//     await db.execute("""
//       CREATE TABLE stock_deductions (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         transaction_item_id INTEGER NOT NULL,
//         batch_id INTEGER NOT NULL,
//         qty_deducted REAL NOT NULL,
//         hpp_per_unit REAL NOT NULL,
//         created_at TEXT DEFAULT (datetime('now','localtime')),
//         FOREIGN KEY (transaction_item_id) REFERENCES transaction_items (id) ON DELETE CASCADE,
//         FOREIGN KEY (batch_id) REFERENCES stock_batches (id) ON DELETE CASCADE
//       )
//     """);
//     await db.execute(
//       "CREATE INDEX idx_deductions_item ON stock_deductions (transaction_item_id);",
//     );
//     await db.execute(
//       "CREATE INDEX idx_deductions_batch ON stock_deductions (batch_id);",
//     );

//     // 10. LOSS_LOGS
//     await db.execute("""
//       CREATE TABLE loss_logs (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         product_id INTEGER NOT NULL,
//         batch_id INTEGER NOT NULL,
//         loss_type TEXT NOT NULL CHECK (loss_type IN ('expired','damaged','stolen','lost','unknown')),
//         qty_lost REAL NOT NULL,
//         modal_per_unit REAL NOT NULL,
//         total_loss REAL NOT NULL,
//         incident_date TEXT NOT NULL,
//         note TEXT,
//         source TEXT NOT NULL DEFAULT 'manual' CHECK (source IN ('manual','audit')),
//         audit_id INTEGER,
//         created_at TEXT DEFAULT (datetime('now','localtime')),
//         FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE,
//         FOREIGN KEY (batch_id) REFERENCES stock_batches (id) ON DELETE CASCADE,
//         FOREIGN KEY (audit_id) REFERENCES audit_sessions (id) ON DELETE SET NULL
//       )
//     """);
//     await db.execute(
//       "CREATE INDEX idx_loss_product ON loss_logs (product_id);",
//     );
//     await db.execute("CREATE INDEX idx_loss_batch ON loss_logs (batch_id);");
//     await db.execute("CREATE INDEX idx_loss_audit ON loss_logs (audit_id);");

//     // 11. CORRECTION_LOGS
//     await db.execute("""
//       CREATE TABLE correction_logs (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         batch_id INTEGER NOT NULL,
//         product_id INTEGER NOT NULL,
//         qty_before REAL NOT NULL,
//         qty_after REAL NOT NULL,
//         qty_diff REAL NOT NULL,
//         reason TEXT NOT NULL,
//         created_at TEXT DEFAULT (datetime('now','localtime')),
//         FOREIGN KEY (batch_id) REFERENCES stock_batches (id) ON DELETE CASCADE,
//         FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE
//       )
//     """);
//     await db.execute(
//       "CREATE INDEX idx_correction_batch ON correction_logs (batch_id);",
//     );
//     await db.execute(
//       "CREATE INDEX idx_correction_product ON correction_logs (product_id);",
//     );

//     // 12. AUDIT_SESSIONS
//     await db.execute("""
//       CREATE TABLE audit_sessions (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         started_at TEXT NOT NULL,
//         finished_at TEXT,
//         status TEXT NOT NULL DEFAULT 'in_progress' CHECK (status IN ('in_progress','completed','cancelled')),
//         total_products INTEGER DEFAULT 0,
//         total_checked INTEGER DEFAULT 0,
//         total_skipped INTEGER DEFAULT 0,
//         total_discrepancy INTEGER DEFAULT 0,
//         total_loss_value REAL DEFAULT 0,
//         note TEXT,
//         created_at TEXT DEFAULT (datetime('now','localtime'))
//       )
//     """);

//     // 13. AUDIT_ITEMS
//     await db.execute("""
//       CREATE TABLE audit_items (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         audit_id INTEGER NOT NULL,
//         product_id INTEGER NOT NULL,
//         qty_system REAL NOT NULL,
//         qty_physical REAL,
//         qty_diff REAL,
//         status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','checked','skipped')),
//         discrepancy_cause TEXT,
//         resolved INTEGER NOT NULL DEFAULT 0,
//         created_at TEXT DEFAULT (datetime('now','localtime')),
//         FOREIGN KEY (audit_id) REFERENCES audit_sessions (id) ON DELETE CASCADE,
//         FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE
//       )
//     """);
//     await db.execute(
//       "CREATE INDEX idx_audit_items_session ON audit_items (audit_id);",
//     );
//     await db.execute(
//       "CREATE INDEX idx_audit_items_product ON audit_items (product_id);",
//     );

//     // 14. DAILY_CLOSINGS
//     await db.execute("""
//       CREATE TABLE daily_closings (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         period_year INTEGER NOT NULL,
//         period_month INTEGER NOT NULL,
//         closed_at TEXT NOT NULL,
//         total_transactions INTEGER NOT NULL DEFAULT 0,
//         total_revenue REAL NOT NULL DEFAULT 0,
//         total_hpp REAL NOT NULL DEFAULT 0,
//         gross_profit REAL NOT NULL DEFAULT 0,
//         total_loss REAL NOT NULL DEFAULT 0,
//         net_profit REAL NOT NULL DEFAULT 0,
//         stock_snapshot_json TEXT,
//         summary_json TEXT,
//         created_at TEXT DEFAULT (datetime('now','localtime'))
//       )
//     """);
//     await db.execute(
//       "CREATE UNIQUE INDEX idx_closings_period ON daily_closings (period_year, period_month);",
//     );

//     // 15. BACKUP_LOGS
//     await db.execute("""
//       CREATE TABLE backup_logs (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         type TEXT NOT NULL CHECK (type IN ('local','google_drive')),
//         "trigger" TEXT NOT NULL CHECK ("trigger" IN ('auto','manual')),
//         status TEXT NOT NULL DEFAULT 'success' CHECK (status IN ('success','failed','partial')),
//         file_ref TEXT,
//         file_size INTEGER,
//         error_msg TEXT,
//         created_at TEXT DEFAULT (datetime('now','localtime'))
//       )
//     """);

//     // 16. SECURITY_LOGS
//     await db.execute("""
//       CREATE TABLE security_logs (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         event_type TEXT NOT NULL CHECK (event_type IN ('unlock_success','unlock_failed','app_locked','timeout_locked')),
//         method TEXT,
//         created_at TEXT DEFAULT (datetime('now','localtime'))
//       )
//     """);

//     // 17. NOTIFICATION_LOGS
//     await db.execute("""
//       CREATE TABLE notification_logs (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         type TEXT NOT NULL CHECK (type IN ('low_stock','out_of_stock','backup_failed','closing_reminder')),
//         ref_id INTEGER,
//         is_read INTEGER NOT NULL DEFAULT 0,
//         created_at TEXT DEFAULT (datetime('now','localtime')),
//         FOREIGN KEY (ref_id) REFERENCES products (id) ON DELETE CASCADE
//       )
//     """);
//     await db.execute(
//       "CREATE INDEX idx_notif_type ON notification_logs (type);",
//     );
//     await db.execute(
//       "CREATE INDEX idx_notif_ref ON notification_logs (ref_id);",
//     );

//     // ==========================================
//     // VIEWS
//     // ==========================================
//     await db.execute("""
//       CREATE VIEW product_stock AS
//       SELECT p.id, p.name, p.barcode, p.sell_price, p.unit, p.type, p.category_id, p.is_active,
//             COALESCE(SUM(sb.qty_remaining), 0) AS stock_qty,
//             COUNT(CASE WHEN sb.qty_remaining > 0 THEN 1 END) AS active_batch_count,
//             COALESCE(
//               (SELECT (sb2.qty_remaining * 1.0 / sb2.qty_initial)
//                 FROM stock_batches sb2
//                 WHERE sb2.product_id = p.id AND sb2.qty_remaining > 0
//                 ORDER BY sb2.id ASC LIMIT 1), 1.0
//             ) AS top_batch_ratio
//       FROM products p
//       LEFT JOIN stock_batches sb ON sb.product_id = p.id
//       WHERE p.is_active = 1
//       GROUP BY p.id;
//     """);

//     await _seedDatabase(db);
//   }

//   // ==========================================
//   // SEED DATA (DEVELOPMENT)
//   // ==========================================
//   Future _seedDatabase(Database db) async {
//     final List<Map<String, String>> settings = [
//       {
//         'key': 'store_name',
//         'value': 'Padeharang Copy Center',
//         'note': 'Nama toko — muncul di struk',
//       },
//       {
//         'key': 'store_address',
//         'value': 'Jl. Contoh No. 1 Pontianak',
//         'note': 'Alamat toko',
//       },
//       {
//         'key': 'store_phone',
//         'value': '0812-xxxx-xxxx',
//         'note': 'Nomor telepon toko',
//       },
//       {'key': 'store_logo_path', 'value': '', 'note': 'Path logo toko lokal'},
//       {'key': 'db_version', 'value': '3', 'note': 'Versi skema database'},
//       {'key': 'currency_symbol', 'value': 'Rp', 'note': 'Simbol mata uang'},
//       {
//         'key': 'date_format',
//         'value': 'DD MMM YYYY',
//         'note': 'Format tanggal tampilan',
//       },
//       {'key': 'time_format', 'value': '24h', 'note': '12h atau 24h'},
//       {
//         'key': 'low_stock_threshold',
//         'value': '5',
//         'note': 'Batas minimum stok sebelum notif low stock',
//       },
//       {'key': 'app_lock_enabled', 'value': '0', 'note': '1 = app lock aktif'},
//       {
//         'key': 'app_lock_timeout_mins',
//         'value': '15',
//         'note': 'Durasi timeout sebelum app terkunci otomatis',
//       },
//       {
//         'key': 'backup_frequency',
//         'value': '2',
//         'note': 'Jumlah backup per hari',
//       },
//       {
//         'key': 'backup_time_1',
//         'value': '08:00',
//         'note': 'Jadwal backup pertama',
//       },
//       {'key': 'backup_time_2', 'value': '20:00', 'note': 'Jadwal backup kedua'},
//       {
//         'key': 'notif_low_stock',
//         'value': '1',
//         'note': '1 = notifikasi stok rendah aktif',
//       },
//       {
//         'key': 'notif_out_of_stock',
//         'value': '1',
//         'note': '1 = notifikasi stok habis aktif',
//       },
//       {
//         'key': 'notif_backup_failed',
//         'value': '1',
//         'note': '1 = notifikasi backup gagal aktif',
//       },
//       {
//         'key': 'notif_closing_reminder',
//         'value': '1',
//         'note': '1 = reminder tutup buku aktif',
//       },
//       {
//         'key': 'notif_closing_time',
//         'value': '20:00',
//         'note': 'Jam notifikasi reminder tutup buku muncul',
//       },
//       {
//         'key': 'show_period_comparison',
//         'value': '1',
//         'note': '1 = tampilkan perbandingan periode di laporan',
//       },
//       {
//         'key': 'google_account_email',
//         'value': '',
//         'note': 'Email akun Google yang terhubung',
//       },
//       {'key': 'google_account_name', 'value': '', 'note': 'Nama akun Google'},
//     ];
//     for (var s in settings) {
//       await db.insert('app_settings', s);
//     }

//     final List<String> categories = [
//       'Umum',
//       'Makanan & Minuman',
//       'ATK',
//       'Sembako',
//       'Kebersihan',
//       'Layanan Jasa',
//       'Lainnya',
//     ];
//     for (int i = 0; i < categories.length; i++) {
//       await db.insert('categories', {
//         'id': i + 1,
//         'name': categories[i],
//         'created_at': '2026-01-01 00:00:00',
//         'updated_at': '2026-01-01 00:00:00',
//       });
//     }

//     final List<Map<String, dynamic>> products = [
//       {
//         'id': 1,
//         'name': 'Indomie Goreng',
//         'category_id': 2,
//         'type': 'physical',
//         'sell_price': 3500.0,
//         'unit': 'pcs',
//         'barcode': '8999999045055',
//         'is_active': 1,
//         'is_prepopulated': 1,
//         'manufacturer': 'PT Indofood',
//         'created_at': '2026-05-01 08:00:00',
//         'updated_at': '2026-05-01 08:00:00',
//       },
//       {
//         'id': 2,
//         'name': 'Aqua 600ml',
//         'category_id': 2,
//         'type': 'physical',
//         'sell_price': 4000.0,
//         'unit': 'pcs',
//         'barcode': '8993560151074',
//         'is_active': 1,
//         'is_prepopulated': 1,
//         'manufacturer': 'PT Danone',
//         'created_at': '2026-05-01 08:00:00',
//         'updated_at': '2026-05-01 08:00:00',
//       },
//       {
//         'id': 3,
//         'name': 'Beras 1kg',
//         'category_id': 4,
//         'type': 'physical',
//         'sell_price': 15000.0,
//         'unit': 'kg',
//         'barcode': '8999999112233',
//         'is_active': 1,
//         'is_prepopulated': 1,
//         'manufacturer': 'Umum',
//         'created_at': '2026-05-01 08:00:00',
//         'updated_at': '2026-05-01 08:00:00',
//       },
//       {
//         'id': 4,
//         'name': 'Pulpen Pilot G-1',
//         'category_id': 3,
//         'type': 'physical',
//         'sell_price': 7000.0,
//         'unit': 'pcs',
//         'barcode': '8997123456789',
//         'is_active': 1,
//         'is_prepopulated': 1,
//         'manufacturer': 'Pilot',
//         'created_at': '2026-05-01 08:00:00',
//         'updated_at': '2026-05-01 08:00:00',
//       },
//       {
//         'id': 5,
//         'name': 'Sabun Lifebuoy',
//         'category_id': 5,
//         'type': 'physical',
//         'sell_price': 5500.0,
//         'unit': 'pcs',
//         'barcode': '8887777001122',
//         'is_active': 1,
//         'is_prepopulated': 1,
//         'manufacturer': 'PT Unilever',
//         'created_at': '2026-05-01 08:00:00',
//         'updated_at': '2026-05-01 08:00:00',
//       },
//       {
//         'id': 6,
//         'name': 'Fotokopi A4 Hitam Putih',
//         'category_id': 6,
//         'type': 'service',
//         'sell_price': 500.0,
//         'unit': 'lembar',
//         'barcode': null,
//         'is_active': 1,
//         'is_prepopulated': 0,
//         'manufacturer': null,
//         'created_at': '2026-05-01 08:00:00',
//         'updated_at': '2026-05-01 08:00:00',
//       },
//       {
//         'id': 7,
//         'name': 'Jilid Spiral A4',
//         'category_id': 6,
//         'type': 'service',
//         'sell_price': 5000.0,
//         'unit': 'buah',
//         'barcode': null,
//         'is_active': 1,
//         'is_prepopulated': 0,
//         'manufacturer': null,
//         'created_at': '2026-05-01 08:00:00',
//         'updated_at': '2026-05-01 08:00:00',
//       },
//       {
//         'id': 8,
//         'name': 'Laminating A4',
//         'category_id': 6,
//         'type': 'service',
//         'sell_price': 3000.0,
//         'unit': 'lembar',
//         'barcode': null,
//         'is_active': 1,
//         'is_prepopulated': 0,
//         'manufacturer': null,
//         'created_at': '2026-05-01 08:00:00',
//         'updated_at': '2026-05-01 08:00:00',
//       },
//     ];
//     for (var p in products) {
//       await db.insert('products', p);
//     }

//     // 🔴 V3 SEED: sell_price null = ikuti products, ada nilai = override
//     // id=3: Indomie varian 75g baru — dijual Rp 4.000, bukan Rp 3.500 default
//     final List<Map<String, dynamic>> batches = [
//       {
//         'id': 1,
//         'product_id': 1,
//         'purchase_price': 2500.0,
//         'qty_initial': 50.0,
//         'qty_remaining': 40.0,
//         'sell_price': null,
//         'barcode_at_batch': '8999999045055',
//         'received_at': '2026-05-01 08:00:00',
//         'note': 'Batch awal',
//         'created_at': '2026-05-01 08:00:00',
//         'updated_at': '2026-05-29 10:00:00',
//       },
//       {
//         'id': 2,
//         'product_id': 1,
//         'purchase_price': 2800.0,
//         'qty_initial': 18.0,
//         'qty_remaining': 18.0,
//         'sell_price': null,
//         'barcode_at_batch': '8999999045055',
//         'received_at': '2026-05-15 08:00:00',
//         'note': 'Restock 15 Mei',
//         'created_at': '2026-05-15 08:00:00',
//         'updated_at': '2026-05-15 08:00:00',
//       },
//       {
//         'id': 3,
//         'product_id': 1,
//         'purchase_price': 2800.0,
//         'qty_initial': 10.0,
//         'qty_remaining': 10.0,
//         'sell_price': 4000.0,
//         'barcode_at_batch': '8999999045062',
//         'received_at': '2026-05-28 08:00:00',
//         'note': 'Varian baru 75g — sell_price override 4000',
//         'created_at': '2026-05-28 08:00:00',
//         'updated_at': '2026-05-28 08:00:00',
//       },
//       {
//         'id': 4,
//         'product_id': 2,
//         'purchase_price': 3000.0,
//         'qty_initial': 24.0,
//         'qty_remaining': 4.0,
//         'sell_price': null,
//         'barcode_at_batch': '8993560151074',
//         'received_at': '2026-05-05 08:00:00',
//         'note': 'Batch awal',
//         'created_at': '2026-05-05 08:00:00',
//         'updated_at': '2026-05-29 09:00:00',
//       },
//       {
//         'id': 5,
//         'product_id': 3,
//         'purchase_price': 12000.0,
//         'qty_initial': 100.0,
//         'qty_remaining': 0.0,
//         'sell_price': null,
//         'barcode_at_batch': '8999999112233',
//         'received_at': '2026-05-01 08:00:00',
//         'note': 'Batch awal',
//         'created_at': '2026-05-01 08:00:00',
//         'updated_at': '2026-05-20 10:00:00',
//       },
//       {
//         'id': 6,
//         'product_id': 4,
//         'purchase_price': 5000.0,
//         'qty_initial': 30.0,
//         'qty_remaining': 30.0,
//         'sell_price': null,
//         'barcode_at_batch': '8997123456789',
//         'received_at': '2026-05-01 08:00:00',
//         'note': 'Batch awal',
//         'created_at': '2026-05-01 08:00:00',
//         'updated_at': '2026-05-01 08:00:00',
//       },
//       {
//         'id': 7,
//         'product_id': 5,
//         'purchase_price': 4000.0,
//         'qty_initial': 36.0,
//         'qty_remaining': 17.0,
//         'sell_price': null,
//         'barcode_at_batch': '8887777001122',
//         'received_at': '2026-05-01 08:00:00',
//         'note': 'Batch awal',
//         'created_at': '2026-05-01 08:00:00',
//         'updated_at': '2026-05-25 14:00:00',
//       },
//     ];
//     for (var b in batches) {
//       await db.insert('stock_batches', b);
//     }

//     final List<Map<String, dynamic>> txs = [
//       {
//         'id': 1,
//         'invoice_number': 'TRX-20260529-001',
//         'total_amount': 16500.0,
//         'amount_paid': 20000.0,
//         'change_amount': 3500.0,
//         'total_hpp': 11000.0,
//         'gross_profit': 5500.0,
//         'status': 'completed',
//         'created_at': '2026-05-29 09:10:00',
//         'updated_at': '2026-05-29 09:10:00',
//       },
//       {
//         'id': 2,
//         'invoice_number': 'TRX-20260529-002',
//         'total_amount': 37000.0,
//         'amount_paid': 40000.0,
//         'change_amount': 3000.0,
//         'total_hpp': 24500.0,
//         'gross_profit': 12500.0,
//         'status': 'completed',
//         'created_at': '2026-05-29 10:25:00',
//         'updated_at': '2026-05-29 10:25:00',
//       },
//       {
//         'id': 3,
//         'invoice_number': 'TRX-20260529-003',
//         'total_amount': 12000.0,
//         'amount_paid': 15000.0,
//         'change_amount': 3000.0,
//         'total_hpp': 9000.0,
//         'gross_profit': 3000.0,
//         'status': 'voided',
//         'created_at': '2026-05-29 11:00:00',
//         'updated_at': '2026-05-29 11:05:00',
//       },
//     ];
//     for (var t in txs) {
//       await db.insert('transactions', t);
//     }

//     final List<Map<String, dynamic>> txItems = [
//       {
//         'id': 1,
//         'transaction_id': 1,
//         'product_id': 1,
//         'product_name': 'Indomie Goreng',
//         'product_type': 'physical',
//         'sell_price': 3500.0,
//         'hpp_per_unit': 2500.0,
//         'qty': 2.0,
//         'subtotal': 7000.0,
//         'total_hpp': 5000.0,
//         'created_at': '2026-05-29 09:10:00',
//       },
//       {
//         'id': 2,
//         'transaction_id': 1,
//         'product_id': 2,
//         'product_name': 'Aqua 600ml',
//         'product_type': 'physical',
//         'sell_price': 4000.0,
//         'hpp_per_unit': 3000.0,
//         'qty': 1.0,
//         'subtotal': 4000.0,
//         'total_hpp': 3000.0,
//         'created_at': '2026-05-29 09:10:00',
//       },
//       {
//         'id': 3,
//         'transaction_id': 1,
//         'product_id': 6,
//         'product_name': 'Fotokopi A4 Hitam Putih',
//         'product_type': 'service',
//         'sell_price': 500.0,
//         'hpp_per_unit': 0.0,
//         'qty': 11.0,
//         'subtotal': 5500.0,
//         'total_hpp': 0.0,
//         'created_at': '2026-05-29 09:10:00',
//       },
//       {
//         'id': 4,
//         'transaction_id': 2,
//         'product_id': 1,
//         'product_name': 'Indomie Goreng',
//         'product_type': 'physical',
//         'sell_price': 3500.0,
//         'hpp_per_unit': 2500.0,
//         'qty': 3.0,
//         'subtotal': 10500.0,
//         'total_hpp': 7500.0,
//         'created_at': '2026-05-29 10:25:00',
//       },
//       {
//         'id': 5,
//         'transaction_id': 2,
//         'product_id': 5,
//         'product_name': 'Sabun Lifebuoy',
//         'product_type': 'physical',
//         'sell_price': 5500.0,
//         'hpp_per_unit': 4000.0,
//         'qty': 3.0,
//         'subtotal': 16500.0,
//         'total_hpp': 12000.0,
//         'created_at': '2026-05-29 10:25:00',
//       },
//       {
//         'id': 6,
//         'transaction_id': 2,
//         'product_id': 8,
//         'product_name': 'Laminating A4',
//         'product_type': 'service',
//         'sell_price': 3000.0,
//         'hpp_per_unit': 0.0,
//         'qty': 2.0,
//         'subtotal': 6000.0,
//         'total_hpp': 0.0,
//         'created_at': '2026-05-29 10:25:00',
//       },
//       {
//         'id': 7,
//         'transaction_id': 2,
//         'product_id': 7,
//         'product_name': 'Jilid Spiral A4',
//         'product_type': 'service',
//         'sell_price': 5000.0,
//         'hpp_per_unit': 0.0,
//         'qty': 1.0,
//         'subtotal': 5000.0,
//         'total_hpp': 0.0,
//         'created_at': '2026-05-29 10:25:00',
//       },
//       {
//         'id': 8,
//         'transaction_id': 3,
//         'product_id': 2,
//         'product_name': 'Aqua 600ml',
//         'product_type': 'physical',
//         'sell_price': 4000.0,
//         'hpp_per_unit': 3000.0,
//         'qty': 3.0,
//         'subtotal': 12000.0,
//         'total_hpp': 9000.0,
//         'created_at': '2026-05-29 11:00:00',
//       },
//     ];
//     for (var ti in txItems) {
//       await db.insert('transaction_items', ti);
//     }

//     final List<Map<String, dynamic>> deductions = [
//       {
//         'id': 1,
//         'transaction_item_id': 1,
//         'batch_id': 1,
//         'qty_deducted': 2.0,
//         'hpp_per_unit': 2500.0,
//         'created_at': '2026-05-29 09:10:00',
//       },
//       {
//         'id': 2,
//         'transaction_item_id': 2,
//         'batch_id': 4,
//         'qty_deducted': 1.0,
//         'hpp_per_unit': 3000.0,
//         'created_at': '2026-05-29 09:10:00',
//       },
//       {
//         'id': 3,
//         'transaction_item_id': 4,
//         'batch_id': 1,
//         'qty_deducted': 3.0,
//         'hpp_per_unit': 2500.0,
//         'created_at': '2026-05-29 10:25:00',
//       },
//       {
//         'id': 4,
//         'transaction_item_id': 5,
//         'batch_id': 7,
//         'qty_deducted': 3.0,
//         'hpp_per_unit': 4000.0,
//         'created_at': '2026-05-29 10:25:00',
//       },
//       {
//         'id': 5,
//         'transaction_item_id': 8,
//         'batch_id': 4,
//         'qty_deducted': 3.0,
//         'hpp_per_unit': 3000.0,
//         'created_at': '2026-05-29 11:00:00',
//       },
//     ];
//     for (var sd in deductions) {
//       await db.insert('stock_deductions', sd);
//     }

//     await db.insert('audit_sessions', {
//       'id': 1,
//       'started_at': '2026-05-29 10:45:00',
//       'finished_at': '2026-05-29 11:30:00',
//       'status': 'completed',
//       'total_products': 5,
//       'total_checked': 5,
//       'total_skipped': 0,
//       'total_discrepancy': 2,
//       'total_loss_value': 21000.0,
//       'created_at': '2026-05-29 10:45:00',
//     });

//     final List<Map<String, dynamic>> losses = [
//       {
//         'id': 1,
//         'product_id': 5,
//         'batch_id': 7,
//         'loss_type': 'expired',
//         'qty_lost': 3.0,
//         'modal_per_unit': 4000.0,
//         'total_loss': 12000.0,
//         'incident_date': '2026-05-25 00:00:00',
//         'note': 'Ditemukan kedaluwarsa saat cek stok',
//         'source': 'manual',
//         'audit_id': null,
//         'created_at': '2026-05-25 14:00:00',
//       },
//       {
//         'id': 2,
//         'product_id': 2,
//         'batch_id': 4,
//         'loss_type': 'stolen',
//         'qty_lost': 3.0,
//         'modal_per_unit': 3000.0,
//         'total_loss': 9000.0,
//         'incident_date': '2026-05-29 00:00:00',
//         'note': 'Ditemukan kurang saat audit fisik',
//         'source': 'audit',
//         'audit_id': 1,
//         'created_at': '2026-05-29 11:30:00',
//       },
//     ];
//     for (var l in losses) {
//       await db.insert('loss_logs', l);
//     }

//     await db.insert('correction_logs', {
//       'id': 1,
//       'batch_id': 1,
//       'product_id': 1,
//       'qty_before': 22.0,
//       'qty_after': 20.0,
//       'qty_diff': -2.0,
//       'reason': 'Salah hitung saat input restock awal',
//       'created_at': '2026-05-05 14:22:00',
//     });

//     final List<Map<String, dynamic>> auditItems = [
//       {
//         'id': 1,
//         'audit_id': 1,
//         'product_id': 1,
//         'qty_system': 23.0,
//         'qty_physical': 23.0,
//         'qty_diff': 0.0,
//         'status': 'checked',
//         'discrepancy_cause': null,
//         'resolved': 1,
//         'created_at': '2026-05-29 10:50:00',
//       },
//       {
//         'id': 2,
//         'audit_id': 1,
//         'product_id': 2,
//         'qty_system': 20.0,
//         'qty_physical': 17.0,
//         'qty_diff': -3.0,
//         'status': 'checked',
//         'discrepancy_cause': 'stolen',
//         'resolved': 1,
//         'created_at': '2026-05-29 11:00:00',
//       },
//       {
//         'id': 3,
//         'audit_id': 1,
//         'product_id': 3,
//         'qty_system': 0.0,
//         'qty_physical': 0.0,
//         'qty_diff': 0.0,
//         'status': 'checked',
//         'discrepancy_cause': null,
//         'resolved': 1,
//         'created_at': '2026-05-29 11:05:00',
//       },
//       {
//         'id': 4,
//         'audit_id': 1,
//         'product_id': 4,
//         'qty_system': 30.0,
//         'qty_physical': 30.0,
//         'qty_diff': 0.0,
//         'status': 'checked',
//         'discrepancy_cause': null,
//         'resolved': 1,
//         'created_at': '2026-05-29 11:10:00',
//       },
//       {
//         'id': 5,
//         'audit_id': 1,
//         'product_id': 5,
//         'qty_system': 17.0,
//         'qty_physical': 17.0,
//         'qty_diff': 0.0,
//         'status': 'checked',
//         'discrepancy_cause': null,
//         'resolved': 1,
//         'created_at': '2026-05-29 11:15:00',
//       },
//     ];
//     for (var ai in auditItems) {
//       await db.insert('audit_items', ai);
//     }

//     final List<Map<String, dynamic>> backups = [
//       {
//         'id': 1,
//         'type': 'google_drive',
//         'trigger': 'auto',
//         'status': 'success',
//         'file_ref': 'drive_file_id_abc123',
//         'file_size': 204800,
//         'created_at': '2026-05-29 08:00:00',
//       },
//       {
//         'id': 2,
//         'type': 'google_drive',
//         'trigger': 'auto',
//         'status': 'failed',
//         'file_ref': null,
//         'file_size': null,
//         'created_at': '2026-05-28 08:00:00',
//       },
//       {
//         'id': 3,
//         'type': 'google_drive',
//         'trigger': 'manual',
//         'status': 'success',
//         'file_ref': 'drive_file_id_def456',
//         'file_size': 204800,
//         'created_at': '2026-05-27 14:30:00',
//       },
//     ];
//     for (var bk in backups) {
//       await db.insert('backup_logs', bk);
//     }

//     final List<Map<String, dynamic>> security = [
//       {
//         'id': 1,
//         'event_type': 'unlock_success',
//         'method': 'biometric',
//         'created_at': '2026-05-29 08:30:00',
//       },
//       {
//         'id': 2,
//         'event_type': 'unlock_failed',
//         'method': 'pin',
//         'created_at': '2026-05-29 08:31:00',
//       },
//       {
//         'id': 3,
//         'event_type': 'unlock_success',
//         'method': 'pin',
//         'created_at': '2026-05-29 08:31:30',
//       },
//       {
//         'id': 4,
//         'event_type': 'timeout_locked',
//         'method': null,
//         'created_at': '2026-05-29 12:00:00',
//       },
//       {
//         'id': 5,
//         'event_type': 'unlock_success',
//         'method': 'biometric',
//         'created_at': '2026-05-29 12:01:00',
//       },
//     ];
//     for (var sec in security) {
//       await db.insert('security_logs', sec);
//     }

//     final List<Map<String, dynamic>> notifications = [
//       {
//         'id': 1,
//         'type': 'low_stock',
//         'ref_id': 2,
//         'is_read': 1,
//         'created_at': '2026-05-29 09:00:00',
//       },
//       {
//         'id': 2,
//         'type': 'out_of_stock',
//         'ref_id': 3,
//         'is_read': 0,
//         'created_at': '2026-05-20 10:00:00',
//       },
//       {
//         'id': 3,
//         'type': 'backup_failed',
//         'ref_id': null,
//         'is_read': 1,
//         'created_at': '2026-05-28 08:05:00',
//       },
//       {
//         'id': 4,
//         'type': 'closing_reminder',
//         'ref_id': null,
//         'is_read': 0,
//         'created_at': '2026-05-29 20:00:00',
//       },
//     ];
//     for (var n in notifications) {
//       await db.insert('notification_logs', n);
//     }
//   }

//   // ==========================================
//   // PUBLIC QUERY HELPERS
//   // ==========================================

//   Future<List<Map<String, dynamic>>> getProductStockCatalog() async {
//     final db = await instance.database;
//     return await db.query('product_stock');
//   }

//   Future<List<Map<String, dynamic>>> getDailyTransactions(
//     String dateString,
//   ) async {
//     final db = await instance.database;
//     return await db.rawQuery(
//       """
//       SELECT id, invoice_number, total_amount, total_hpp, gross_profit, status,
//              strftime('%H:%M', created_at) as time_only
//       FROM transactions WHERE created_at LIKE ? ORDER BY created_at DESC
//     """,
//       ['$dateString%'],
//     );
//   }

//   Future<List<Map<String, dynamic>>> getTopProducts(
//     String startDate,
//     String endDate,
//   ) async {
//     final db = await instance.database;
//     return await db.rawQuery(
//       """
//       SELECT product_name as name,
//              SUM(qty) || ' ' || (SELECT unit FROM products WHERE id = ti.product_id) as qty,
//              'Rp ' || SUM(subtotal) as total
//       FROM transaction_items ti
//       WHERE created_at BETWEEN ? AND ?
//       GROUP BY product_id ORDER BY SUM(subtotal) DESC LIMIT 3
//     """,
//       [startDate, endDate],
//     );
//   }

//   Future<void> simpanTransaksiCepat(double totalNominal) async {
//     final db = await instance.database;
//     await db.transaction((txn) async {
//       final now = DateTime.now();
//       final invoiceNumber =
//           "TRX-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}";
//       int transactionId = await txn.insert('transactions', {
//         'invoice_number': invoiceNumber,
//         'total_amount': totalNominal,
//         'amount_paid': totalNominal,
//         'change_amount': 0.0,
//         'total_hpp': 0.0,
//         'gross_profit': totalNominal,
//         'status': 'completed',
//       });
//       await txn.insert('transaction_items', {
//         'transaction_id': transactionId,
//         'product_id': null,
//         'product_name': 'Manual / Transaksi Cepat',
//         'product_type': 'service',
//         'sell_price': totalNominal,
//         'hpp_per_unit': 0.0,
//         'qty': 1.0,
//         'subtotal': totalNominal,
//         'total_hpp': 0.0,
//       });
//     });
//   }

//   Future<void> simpanTransaksiLengkap(
//     double totalNominal,
//     List<Map<String, dynamic>> keranjang,
//   ) async {
//     final db = await instance.database;
//     await db.transaction((txn) async {
//       final now = DateTime.now();
//       final invoiceNumber =
//           "TRX-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}";
//       double totalHppSemuaItem = keranjang.fold(
//         0.0,
//         (sum, item) => sum + (item['total_hpp'] ?? 0.0),
//       );
//       int transactionId = await txn.insert('transactions', {
//         'invoice_number': invoiceNumber,
//         'total_amount': totalNominal,
//         'amount_paid': totalNominal,
//         'change_amount': 0.0,
//         'total_hpp': totalHppSemuaItem,
//         'gross_profit': totalNominal - totalHppSemuaItem,
//         'status': 'completed',
//       });
//       for (var item in keranjang) {
//         await txn.insert('transaction_items', {
//           'transaction_id': transactionId,
//           'product_id': item['product_id'],
//           'product_name': item['product_name'],
//           'product_type': item['product_type'] ?? 'physical',
//           'sell_price': item['sell_price'],
//           'hpp_per_unit': item['hpp_per_unit'] ?? 0.0,
//           'qty': item['qty'],
//           'subtotal': item['subtotal'],
//           'total_hpp': item['total_hpp'] ?? 0.0,
//         });
//       }
//     });
//   }

//   Future<void> cekIsiTabelTransaksi() async {
//     final db = await instance.database;
//     final now = DateTime.now();
//     final stringHariIni =
//         "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
//     final stringBulanIni =
//         "${now.year}-${now.month.toString().padLeft(2, '0')}";
//     final transaksiAll = await db.query(
//       'transactions',
//       orderBy: 'created_at DESC',
//     );
//     debugPrint("📋 TOTAL TRANSACTIONS: ${transaksiAll.length}");
//     for (var row in transaksiAll) {
//       debugPrint(
//         "   • [${row['id']}] ${row['invoice_number']} | Rp ${row['total_amount']} | ${row['status']}",
//       );
//     }
//     final transaksiHariIni = await db.rawQuery(
//       "SELECT * FROM transactions WHERE strftime('%Y-%m-%d', created_at) = ? ORDER BY created_at DESC",
//       [stringHariIni],
//     );
//     debugPrint("📅 HARI INI: ${transaksiHariIni.length} trx");
//     final summary = await db.rawQuery(
//       "SELECT COUNT(*) as t, COALESCE(SUM(total_amount),0) as o, COALESCE(SUM(gross_profit),0) as u FROM transactions WHERE strftime('%Y-%m', created_at) = ? AND status = 'completed'",
//       [stringBulanIni],
//     );
//     debugPrint(
//       "📊 BULAN INI: ${summary.first['t']} trx | Omzet Rp ${summary.first['o']} | Untung Rp ${summary.first['u']}",
//     );
//   }

//   Future<List<Map<String, dynamic>>> getUnusedFmcgProducts({
//     String keyword = "",
//   }) async {
//     final db = await instance.database;
//     String sql =
//         "SELECT * FROM products WHERE is_prepopulated = 1 AND barcode NOT IN (SELECT barcode FROM products WHERE is_prepopulated = 0 AND is_active = 1)";
//     List<dynamic> args = [];
//     if (keyword.isNotEmpty) {
//       sql += " AND (name LIKE ? OR barcode LIKE ?)";
//       args.addAll(['%$keyword%', '%$keyword%']);
//     }
//     sql += " ORDER BY name ASC LIMIT 100";
//     return await db.rawQuery(sql, args);
//   }
// }

import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelperNew {
  static const String _databaseName = "kasir_digital.db";

  // Tidak ada versioning — untuk dev, cukup uninstall lalu install ulang
  // jika ada perubahan skema. Lebih simpel dari onUpgrade.
  static const int _databaseVersion = 1;

  DatabaseHelperNew._privateConstructor();
  static final DatabaseHelperNew instance =
      DatabaseHelperNew._privateConstructor();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), _databaseName);
    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
      onConfigure: _onConfigure,
    );
  }

  Future _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future _onCreate(Database db, int version) async {
    // ================================================================
    // CATATAN TIPE DATA HARGA:
    // Semua kolom harga (sell_price, purchase_price, subtotal, dll.)
    // menggunakan INTEGER (satuan Rupiah bulat, bukan desimal).
    // - Di Dart: int
    // - Di SQLite: INTEGER
    // Alasan: REAL/double prone to floating point precision bug
    // (misal: 3500.0 + 1500.0 bisa jadi 4999.9999999999 di float)
    // ================================================================

    // 1. APP_SETTINGS
    await db.execute("""
      CREATE TABLE app_settings (
        key   TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        note  TEXT
      )
    """);

    // 2. CATEGORIES
    await db.execute("""
      CREATE TABLE categories (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        name       TEXT NOT NULL UNIQUE,
        created_at TEXT DEFAULT (datetime('now','localtime')),
        updated_at TEXT DEFAULT (datetime('now','localtime'))
      )
    """);

    // TABEL BARU: FMCG_CATALOG
    // Data referensi murni — bukan milik toko, tidak ikut backup toko,
    // tidak di-FK ketat oleh tabel lain. Fungsinya cuma sumber autofill.
    await db.execute("""
  CREATE TABLE fmcg_catalog (
    id           INTEGER PRIMARY KEY AUTOINCREMENT,
    name         TEXT    NOT NULL,
    barcode      TEXT    UNIQUE,
    category_id  INTEGER,        -- kategori "saran", bukan FK ketat
    unit         TEXT    NOT NULL DEFAULT 'pcs',
    manufacturer TEXT,
    created_at   TEXT    DEFAULT (datetime('now','localtime'))
  )
""");
    await db.execute("CREATE INDEX idx_fmcg_barcode ON fmcg_catalog (barcode)");
    await db.execute("CREATE INDEX idx_fmcg_name    ON fmcg_catalog (name)");

    // 3. PRODUCTS
    // 3. PRODUCTS — is_prepopulated DIHAPUS, sudah tidak relevan
    await db.execute("""
  CREATE TABLE products (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    name            TEXT    NOT NULL,
    category_id     INTEGER,
    type            TEXT    NOT NULL DEFAULT 'physical'
                            CHECK (type IN ('physical','service')),
    sell_price      INTEGER NOT NULL DEFAULT 0,
    unit            TEXT    NOT NULL DEFAULT 'pcs',
    barcode         TEXT    UNIQUE,
    is_active       INTEGER NOT NULL DEFAULT 1,
    manufacturer    TEXT,
    image_path      TEXT,
    source_fmcg_id  INTEGER,   -- opsional, sekadar jejak "disalin dari katalog FMCG mana"
                                -- TANPA FK constraint ketat, karena fmcg_catalog
                                -- bisa di-refresh/diganti tanpa harus jaga integritas tabel ini
    created_at      TEXT    DEFAULT (datetime('now','localtime')),
    updated_at      TEXT    DEFAULT (datetime('now','localtime')),
    FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE SET NULL
  )
""");
    await db.execute("CREATE INDEX idx_products_barcode ON products (barcode)");
    await db.execute("CREATE INDEX idx_products_name   ON products (name)");
    await db.execute(
      "CREATE INDEX idx_products_active ON products (is_active)",
    );
    await db.execute("CREATE INDEX idx_products_type   ON products (type)");

    // 4. BARCODE_ALIASES
    await db.execute("""
      CREATE TABLE barcode_aliases (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL,
        barcode    TEXT    NOT NULL UNIQUE,
        note       TEXT,
        is_active  INTEGER NOT NULL DEFAULT 1,
        created_at TEXT    DEFAULT (datetime('now','localtime')),
        FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE
      )
    """);
    await db.execute(
      "CREATE INDEX idx_barcode_aliases_product ON barcode_aliases (product_id)",
    );
    await db.execute(
      "CREATE INDEX idx_barcode_aliases_barcode ON barcode_aliases (barcode)",
    );

    // 5. PRODUCT_NOTES
    await db.execute("""
      CREATE TABLE product_notes (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL,
        note       TEXT    NOT NULL,
        created_at TEXT    DEFAULT (datetime('now','localtime')),
        updated_at TEXT    DEFAULT (datetime('now','localtime')),
        FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE
      )
    """);
    await db.execute(
      "CREATE INDEX idx_product_notes_product ON product_notes (product_id)",
    );

    // 6. STOCK_BATCHES
    // sell_price:
    //   NULL      → pakai sell_price dari tabel products (default)
    //   ADA NILAI → override harga jual khusus untuk batch ini saja
    // qty_initial & qty_remaining memakai INTEGER (unit terkecil = 1 satuan).
    // Jika produkmu butuh pecahan (misal beras 0.5 kg), ganti ke REAL khusus kolom qty.
    await db.execute("""
      CREATE TABLE stock_batches (
        id               INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id       INTEGER NOT NULL,
        purchase_price   INTEGER NOT NULL DEFAULT 0,
        qty_initial      INTEGER NOT NULL,
        qty_remaining    INTEGER NOT NULL,
        sell_price       INTEGER DEFAULT NULL,
        barcode_at_batch TEXT,
        received_at      TEXT    DEFAULT (datetime('now','localtime')),
        receipt_photo    TEXT,
        note             TEXT,
        created_at       TEXT    DEFAULT (datetime('now','localtime')),
        updated_at       TEXT    DEFAULT (datetime('now','localtime')),
        FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE
      )
    """);
    await db.execute(
      "CREATE INDEX idx_stock_batches_product ON stock_batches (product_id)",
    );
    await db.execute(
      "CREATE INDEX idx_stock_batches_fifo    ON stock_batches (product_id, received_at)",
    );

    // 7. TRANSACTIONS
    await db.execute("""
      CREATE TABLE transactions (
        id             INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_number TEXT    NOT NULL UNIQUE,
        total_amount   INTEGER NOT NULL DEFAULT 0,
        amount_paid    INTEGER NOT NULL DEFAULT 0,
        change_amount  INTEGER NOT NULL DEFAULT 0,
        total_hpp      INTEGER NOT NULL DEFAULT 0,
        gross_profit   INTEGER NOT NULL DEFAULT 0,
        status         TEXT    NOT NULL DEFAULT 'completed'
                               CHECK (status IN ('completed','voided')),
        voided_at      TEXT,
        void_reason    TEXT,
        note           TEXT,
        created_at     TEXT    DEFAULT (datetime('now','localtime')),
        updated_at     TEXT    DEFAULT (datetime('now','localtime'))
      )
    """);
    await db.execute(
      "CREATE INDEX idx_transactions_date    ON transactions (created_at)",
    );
    await db.execute(
      "CREATE INDEX idx_transactions_status  ON transactions (status)",
    );
    await db.execute(
      "CREATE INDEX idx_transactions_invoice ON transactions (invoice_number)",
    );

    // 8. TRANSACTION_ITEMS
    await db.execute("""
      CREATE TABLE transaction_items (
        id               INTEGER PRIMARY KEY AUTOINCREMENT,
        transaction_id   INTEGER NOT NULL,
        product_id       INTEGER,
        product_name     TEXT    NOT NULL,
        product_type     TEXT    NOT NULL CHECK (product_type IN ('physical','service')),
        sell_price       INTEGER NOT NULL,
        hpp_per_unit     INTEGER NOT NULL DEFAULT 0,
        qty              INTEGER NOT NULL,
        subtotal         INTEGER NOT NULL,
        total_hpp        INTEGER NOT NULL DEFAULT 0,
        created_at       TEXT    DEFAULT (datetime('now','localtime')),
        FOREIGN KEY (transaction_id) REFERENCES transactions (id) ON DELETE CASCADE,
        FOREIGN KEY (product_id)     REFERENCES products (id)     ON DELETE SET NULL
      )
    """);
    await db.execute(
      "CREATE INDEX idx_tx_items_transaction ON transaction_items (transaction_id)",
    );
    await db.execute(
      "CREATE INDEX idx_tx_items_product     ON transaction_items (product_id)",
    );

    // 9. STOCK_DEDUCTIONS
    await db.execute("""
      CREATE TABLE stock_deductions (
        id                  INTEGER PRIMARY KEY AUTOINCREMENT,
        transaction_item_id INTEGER NOT NULL,
        batch_id            INTEGER NOT NULL,
        qty_deducted        INTEGER NOT NULL,
        hpp_per_unit        INTEGER NOT NULL,
        created_at          TEXT    DEFAULT (datetime('now','localtime')),
        FOREIGN KEY (transaction_item_id) REFERENCES transaction_items (id) ON DELETE CASCADE,
        FOREIGN KEY (batch_id)            REFERENCES stock_batches (id)     ON DELETE CASCADE
      )
    """);
    await db.execute(
      "CREATE INDEX idx_deductions_item  ON stock_deductions (transaction_item_id)",
    );
    await db.execute(
      "CREATE INDEX idx_deductions_batch ON stock_deductions (batch_id)",
    );

    // 10. LOSS_LOGS
    await db.execute("""
      CREATE TABLE loss_logs (
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id    INTEGER NOT NULL,
        batch_id      INTEGER NOT NULL,
        loss_type     TEXT    NOT NULL
                              CHECK (loss_type IN ('expired','damaged','stolen','lost','unknown')),
        qty_lost      INTEGER NOT NULL,
        modal_per_unit INTEGER NOT NULL,
        total_loss    INTEGER NOT NULL,
        incident_date TEXT    NOT NULL,
        note          TEXT,
        source        TEXT    NOT NULL DEFAULT 'manual'
                              CHECK (source IN ('manual','audit')),
        audit_id      INTEGER,
        created_at    TEXT    DEFAULT (datetime('now','localtime')),
        FOREIGN KEY (product_id) REFERENCES products (id)       ON DELETE CASCADE,
        FOREIGN KEY (batch_id)   REFERENCES stock_batches (id)  ON DELETE CASCADE,
        FOREIGN KEY (audit_id)   REFERENCES audit_sessions (id) ON DELETE SET NULL
      )
    """);
    await db.execute("CREATE INDEX idx_loss_product ON loss_logs (product_id)");
    await db.execute("CREATE INDEX idx_loss_batch   ON loss_logs (batch_id)");
    await db.execute("CREATE INDEX idx_loss_audit   ON loss_logs (audit_id)");

    // 11. CORRECTION_LOGS
    await db.execute("""
      CREATE TABLE correction_logs (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        batch_id   INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        qty_before INTEGER NOT NULL,
        qty_after  INTEGER NOT NULL,
        qty_diff   INTEGER NOT NULL,
        reason     TEXT    NOT NULL,
        created_at TEXT    DEFAULT (datetime('now','localtime')),
        FOREIGN KEY (batch_id)   REFERENCES stock_batches (id) ON DELETE CASCADE,
        FOREIGN KEY (product_id) REFERENCES products (id)      ON DELETE CASCADE
      )
    """);
    await db.execute(
      "CREATE INDEX idx_correction_batch   ON correction_logs (batch_id)",
    );
    await db.execute(
      "CREATE INDEX idx_correction_product ON correction_logs (product_id)",
    );

    // 12. AUDIT_SESSIONS
    await db.execute("""
      CREATE TABLE audit_sessions (
        id                  INTEGER PRIMARY KEY AUTOINCREMENT,
        started_at          TEXT    NOT NULL,
        finished_at         TEXT,
        status              TEXT    NOT NULL DEFAULT 'in_progress'
                                    CHECK (status IN ('in_progress','completed','cancelled')),
        total_products      INTEGER DEFAULT 0,
        total_checked       INTEGER DEFAULT 0,
        total_skipped       INTEGER DEFAULT 0,
        total_discrepancy   INTEGER DEFAULT 0,
        total_loss_value    INTEGER DEFAULT 0,
        note                TEXT,
        created_at          TEXT    DEFAULT (datetime('now','localtime'))
      )
    """);

    // 13. AUDIT_ITEMS
    // qty_system & qty_physical INTEGER — sama dengan stock_batches
    await db.execute("""
      CREATE TABLE audit_items (
        id                 INTEGER PRIMARY KEY AUTOINCREMENT,
        audit_id           INTEGER NOT NULL,
        product_id         INTEGER NOT NULL,
        qty_system         INTEGER NOT NULL,
        qty_physical       INTEGER,
        qty_diff           INTEGER,
        status             TEXT    NOT NULL DEFAULT 'pending'
                                   CHECK (status IN ('pending','checked','skipped')),
        discrepancy_cause  TEXT,
        resolved           INTEGER NOT NULL DEFAULT 0,
        created_at         TEXT    DEFAULT (datetime('now','localtime')),
        FOREIGN KEY (audit_id)   REFERENCES audit_sessions (id) ON DELETE CASCADE,
        FOREIGN KEY (product_id) REFERENCES products (id)       ON DELETE CASCADE
      )
    """);
    await db.execute(
      "CREATE INDEX idx_audit_items_session ON audit_items (audit_id)",
    );
    await db.execute(
      "CREATE INDEX idx_audit_items_product ON audit_items (product_id)",
    );

    // 14. DAILY_CLOSINGS
    await db.execute("""
      CREATE TABLE daily_closings (
        id                    INTEGER PRIMARY KEY AUTOINCREMENT,
        period_year           INTEGER NOT NULL,
        period_month          INTEGER NOT NULL,
        closed_at             TEXT    NOT NULL,
        total_transactions    INTEGER NOT NULL DEFAULT 0,
        total_revenue         INTEGER NOT NULL DEFAULT 0,
        total_hpp             INTEGER NOT NULL DEFAULT 0,
        gross_profit          INTEGER NOT NULL DEFAULT 0,
        total_loss            INTEGER NOT NULL DEFAULT 0,
        net_profit            INTEGER NOT NULL DEFAULT 0,
        stock_snapshot_json   TEXT,
        summary_json          TEXT,
        created_at            TEXT    DEFAULT (datetime('now','localtime'))
      )
    """);
    await db.execute(
      "CREATE UNIQUE INDEX idx_closings_period ON daily_closings (period_year, period_month)",
    );

    // 15. BACKUP_LOGS
    await db.execute("""
      CREATE TABLE backup_logs (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        type       TEXT    NOT NULL CHECK (type IN ('local','google_drive')),
        "trigger"  TEXT    NOT NULL CHECK ("trigger" IN ('auto','manual')),
        status     TEXT    NOT NULL DEFAULT 'success'
                           CHECK (status IN ('success','failed','partial')),
        file_ref   TEXT,
        file_size  INTEGER,
        error_msg  TEXT,
        created_at TEXT    DEFAULT (datetime('now','localtime'))
      )
    """);

    // 16. SECURITY_LOGS
    await db.execute("""
      CREATE TABLE security_logs (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        event_type TEXT NOT NULL
                        CHECK (event_type IN ('unlock_success','unlock_failed','app_locked','timeout_locked')),
        method     TEXT,
        created_at TEXT DEFAULT (datetime('now','localtime'))
      )
    """);

    // 17. NOTIFICATION_LOGS
    await db.execute("""
      CREATE TABLE notification_logs (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        type       TEXT    NOT NULL
                           CHECK (type IN ('low_stock','out_of_stock','backup_failed','closing_reminder')),
        ref_id     INTEGER,
        is_read    INTEGER NOT NULL DEFAULT 0,
        created_at TEXT    DEFAULT (datetime('now','localtime')),
        FOREIGN KEY (ref_id) REFERENCES products (id) ON DELETE CASCADE
      )
    """);
    await db.execute("CREATE INDEX idx_notif_type ON notification_logs (type)");
    await db.execute(
      "CREATE INDEX idx_notif_ref  ON notification_logs (ref_id)",
    );

    // ================================================================
    // VIEW: product_stock
    // Menggabungkan produk dengan total stok dari batch aktif.
    // top_batch_ratio: rasio sisa/awal batch FIFO pertama (untuk progress bar)
    // ================================================================
    await db.execute("""
      CREATE VIEW product_stock AS
      SELECT
        p.id,
        p.name,
        p.barcode,
        p.sell_price,
        p.unit,
        p.type,
        p.category_id,
        p.is_active,
        COALESCE(SUM(sb.qty_remaining), 0)                        AS stock_qty,
        COUNT(CASE WHEN sb.qty_remaining > 0 THEN 1 END)          AS active_batch_count,
        COALESCE(
          (SELECT CAST(sb2.qty_remaining AS REAL) / sb2.qty_initial
           FROM   stock_batches sb2
           WHERE  sb2.product_id = p.id AND sb2.qty_remaining > 0
           ORDER  BY sb2.received_at ASC LIMIT 1),
          1.0
        )                                                          AS top_batch_ratio
      FROM  products p
      LEFT  JOIN stock_batches sb ON sb.product_id = p.id
      WHERE p.is_active = 1
      GROUP BY p.id
    """);

    await _seedDatabase(db);
  }

  // ================================================================
  // SEED DATA — harga pakai INTEGER (Rupiah bulat, tanpa .0)
  // ================================================================
  Future _seedDatabase(Database db) async {
    // SEED: FMCG_CATALOG — data katalog referensi (BUKAN produk toko)
    final fmcgCatalog = <Map<String, dynamic>>[
      {
        'id': 1,
        'name': 'Indomie Goreng',
        'barcode': '8999999045055',
        'category_id': 2,
        'unit': 'pcs',
        'manufacturer': 'PT Indofood',
      },
      {
        'id': 2,
        'name': 'Indomie Goreng 75g',
        'barcode': '8999999045062',
        'category_id': 2,
        'unit': 'pcs',
        'manufacturer': 'PT Indofood',
      },
      {
        'id': 3,
        'name': 'Aqua 600ml',
        'barcode': '8993560151074',
        'category_id': 2,
        'unit': 'pcs',
        'manufacturer': 'PT Danone',
      },
      {
        'id': 4,
        'name': 'Beras 1kg',
        'barcode': '8999999112233',
        'category_id': 4,
        'unit': 'kg',
        'manufacturer': 'Umum',
      },
      {
        'id': 5,
        'name': 'Pulpen Pilot G-1',
        'barcode': '8997123456789',
        'category_id': 3,
        'unit': 'pcs',
        'manufacturer': 'Pilot',
      },
      {
        'id': 6,
        'name': 'Sabun Lifebuoy',
        'barcode': '8887777001122',
        'category_id': 5,
        'unit': 'pcs',
        'manufacturer': 'PT Unilever',
      },
    ];
    for (final f in fmcgCatalog) await db.insert('fmcg_catalog', f);

    // APP_SETTINGS
    final settings = <Map<String, String>>[
      {
        'key': 'store_name',
        'value': 'Padeharang Copy Center',
        'note': 'Nama toko — muncul di struk',
      },
      {
        'key': 'store_address',
        'value': 'Jl. Contoh No. 1 Pontianak',
        'note': 'Alamat toko',
      },
      {
        'key': 'store_phone',
        'value': '0812-xxxx-xxxx',
        'note': 'Nomor telepon toko',
      },
      {'key': 'store_logo_path', 'value': '', 'note': 'Path logo toko lokal'},
      {'key': 'currency_symbol', 'value': 'Rp', 'note': 'Simbol mata uang'},
      {
        'key': 'date_format',
        'value': 'DD MMM YYYY',
        'note': 'Format tanggal tampilan',
      },
      {'key': 'time_format', 'value': '24h', 'note': '12h atau 24h'},
      {
        'key': 'low_stock_threshold',
        'value': '5',
        'note': 'Batas minimum stok sebelum notif low stock',
      },
      {'key': 'app_lock_enabled', 'value': '0', 'note': '1 = app lock aktif'},
      {
        'key': 'app_lock_timeout_mins',
        'value': '15',
        'note': 'Durasi timeout sebelum app terkunci otomatis',
      },
      {
        'key': 'backup_frequency',
        'value': '2',
        'note': 'Jumlah backup per hari',
      },
      {
        'key': 'backup_time_1',
        'value': '08:00',
        'note': 'Jadwal backup pertama',
      },
      {'key': 'backup_time_2', 'value': '20:00', 'note': 'Jadwal backup kedua'},
      {
        'key': 'notif_low_stock',
        'value': '1',
        'note': '1 = notif stok rendah aktif',
      },
      {
        'key': 'notif_out_of_stock',
        'value': '1',
        'note': '1 = notif stok habis aktif',
      },
      {
        'key': 'notif_backup_failed',
        'value': '1',
        'note': '1 = notif backup gagal aktif',
      },
      {
        'key': 'notif_closing_reminder',
        'value': '1',
        'note': '1 = reminder tutup buku aktif',
      },
      {
        'key': 'notif_closing_time',
        'value': '20:00',
        'note': 'Jam notif reminder tutup buku',
      },
      {
        'key': 'show_period_comparison',
        'value': '1',
        'note': '1 = tampilkan perbandingan periode di laporan',
      },
      {
        'key': 'google_account_email',
        'value': '',
        'note': 'Email akun Google yang terhubung',
      },
      {'key': 'google_account_name', 'value': '', 'note': 'Nama akun Google'},
    ];
    for (final s in settings) await db.insert('app_settings', s);

    // CATEGORIES
    final categories = [
      'Umum',
      'Makanan & Minuman',
      'ATK',
      'Sembako',
      'Kebersihan',
      'Layanan Jasa',
      'Lainnya',
    ];
    for (int i = 0; i < categories.length; i++) {
      await db.insert('categories', {
        'id': i + 1,
        'name': categories[i],
        'created_at': '2026-01-01 00:00:00',
        'updated_at': '2026-01-01 00:00:00',
      });
    }

    // PRODUCTS — sell_price INTEGER
    // SEED: PRODUCTS — produk yang BENAR-BENAR sudah dijual toko ini
    // (source_fmcg_id menunjuk ke fmcg_catalog di atas, hanya sebagai jejak —
    //  bukan FK ketat, jadi aman walau fmcg_catalog suatu saat diubah/refresh)
    final products = <Map<String, dynamic>>[
      {
        'id': 1,
        'name': 'Indomie Goreng',
        'category_id': 2,
        'type': 'physical',
        'sell_price': 3500,
        'unit': 'pcs',
        'barcode': '8999999045055',
        'is_active': 1,
        'manufacturer': 'PT Indofood',
        'source_fmcg_id': 1,
        'created_at': '2026-05-01 08:00:00',
        'updated_at': '2026-05-01 08:00:00',
      },
      {
        'id': 2,
        'name': 'Aqua 600ml',
        'category_id': 2,
        'type': 'physical',
        'sell_price': 4000,
        'unit': 'pcs',
        'barcode': '8993560151074',
        'is_active': 1,
        'manufacturer': 'PT Danone',
        'source_fmcg_id': 3,
        'created_at': '2026-05-01 08:00:00',
        'updated_at': '2026-05-01 08:00:00',
      },
      {
        'id': 3,
        'name': 'Beras 1kg',
        'category_id': 4,
        'type': 'physical',
        'sell_price': 15000,
        'unit': 'kg',
        'barcode': '8999999112233',
        'is_active': 1,
        'manufacturer': 'Umum',
        'source_fmcg_id': 4,
        'created_at': '2026-05-01 08:00:00',
        'updated_at': '2026-05-01 08:00:00',
      },
      {
        'id': 4,
        'name': 'Pulpen Pilot G-1',
        'category_id': 3,
        'type': 'physical',
        'sell_price': 7000,
        'unit': 'pcs',
        'barcode': '8997123456789',
        'is_active': 1,
        'manufacturer': 'Pilot',
        'source_fmcg_id': 5,
        'created_at': '2026-05-01 08:00:00',
        'updated_at': '2026-05-01 08:00:00',
      },
      {
        'id': 5,
        'name': 'Sabun Lifebuoy',
        'category_id': 5,
        'type': 'physical',
        'sell_price': 5500,
        'unit': 'pcs',
        'barcode': '8887777001122',
        'is_active': 1,
        'manufacturer': 'PT Unilever',
        'source_fmcg_id': 6,
        'created_at': '2026-05-01 08:00:00',
        'updated_at': '2026-05-01 08:00:00',
      },
      // Produk jasa (Fotokopi, Jilid, Laminating) TIDAK punya source_fmcg_id
      // karena jasa tidak ada di katalog FMCG — null secara default
      {
        'id': 6,
        'name': 'Fotokopi A4 Hitam Putih',
        'category_id': 6,
        'type': 'service',
        'sell_price': 500,
        'unit': 'lembar',
        'barcode': null,
        'is_active': 1,
        'manufacturer': null,
        'created_at': '2026-05-01 08:00:00',
        'updated_at': '2026-05-01 08:00:00',
      },
      {
        'id': 7,
        'name': 'Jilid Spiral A4',
        'category_id': 6,
        'type': 'service',
        'sell_price': 5000,
        'unit': 'buah',
        'barcode': null,
        'is_active': 1,
        'manufacturer': null,
        'created_at': '2026-05-01 08:00:00',
        'updated_at': '2026-05-01 08:00:00',
      },
      {
        'id': 8,
        'name': 'Laminating A4',
        'category_id': 6,
        'type': 'service',
        'sell_price': 3000,
        'unit': 'lembar',
        'barcode': null,
        'is_active': 1,
        'manufacturer': null,
        'created_at': '2026-05-01 08:00:00',
        'updated_at': '2026-05-01 08:00:00',
      },
    ];
    for (final p in products) await db.insert('products', p);

    // STOCK_BATCHES — purchase_price & sell_price INTEGER, qty INTEGER
    // id=3: Indomie varian 75g — sell_price override 4000
    final batches = <Map<String, dynamic>>[
      {
        'id': 1,
        'product_id': 1,
        'purchase_price': 2500,
        'qty_initial': 50,
        'qty_remaining': 40,
        'sell_price': null,
        'barcode_at_batch': '8999999045055',
        'received_at': '2026-05-01 08:00:00',
        'note': 'Batch awal',
        'created_at': '2026-05-01 08:00:00',
        'updated_at': '2026-05-29 10:00:00',
      },
      {
        'id': 2,
        'product_id': 1,
        'purchase_price': 2800,
        'qty_initial': 18,
        'qty_remaining': 18,
        'sell_price': null,
        'barcode_at_batch': '8999999045055',
        'received_at': '2026-05-15 08:00:00',
        'note': 'Restock 15 Mei',
        'created_at': '2026-05-15 08:00:00',
        'updated_at': '2026-05-15 08:00:00',
      },
      {
        'id': 3,
        'product_id': 1,
        'purchase_price': 2800,
        'qty_initial': 10,
        'qty_remaining': 10,
        'sell_price': 4000,
        'barcode_at_batch': '8999999045062',
        'received_at': '2026-05-28 08:00:00',
        'note': 'Varian 75g — override 4000',
        'created_at': '2026-05-28 08:00:00',
        'updated_at': '2026-05-28 08:00:00',
      },
      {
        'id': 4,
        'product_id': 2,
        'purchase_price': 3000,
        'qty_initial': 24,
        'qty_remaining': 4,
        'sell_price': null,
        'barcode_at_batch': '8993560151074',
        'received_at': '2026-05-05 08:00:00',
        'note': 'Batch awal',
        'created_at': '2026-05-05 08:00:00',
        'updated_at': '2026-05-29 09:00:00',
      },
      {
        'id': 5,
        'product_id': 3,
        'purchase_price': 12000,
        'qty_initial': 100,
        'qty_remaining': 0,
        'sell_price': null,
        'barcode_at_batch': '8999999112233',
        'received_at': '2026-05-01 08:00:00',
        'note': 'Batch awal',
        'created_at': '2026-05-01 08:00:00',
        'updated_at': '2026-05-20 10:00:00',
      },
      {
        'id': 6,
        'product_id': 4,
        'purchase_price': 5000,
        'qty_initial': 30,
        'qty_remaining': 30,
        'sell_price': null,
        'barcode_at_batch': '8997123456789',
        'received_at': '2026-05-01 08:00:00',
        'note': 'Batch awal',
        'created_at': '2026-05-01 08:00:00',
        'updated_at': '2026-05-01 08:00:00',
      },
      {
        'id': 7,
        'product_id': 5,
        'purchase_price': 4000,
        'qty_initial': 36,
        'qty_remaining': 17,
        'sell_price': null,
        'barcode_at_batch': '8887777001122',
        'received_at': '2026-05-01 08:00:00',
        'note': 'Batch awal',
        'created_at': '2026-05-01 08:00:00',
        'updated_at': '2026-05-25 14:00:00',
      },
    ];
    for (final b in batches) await db.insert('stock_batches', b);

    // TRANSACTIONS — semua harga INTEGER
    final txs = <Map<String, dynamic>>[
      {
        'id': 1,
        'invoice_number': 'TRX-20260529-001',
        'total_amount': 16500,
        'amount_paid': 20000,
        'change_amount': 3500,
        'total_hpp': 11000,
        'gross_profit': 5500,
        'status': 'completed',
        'created_at': '2026-05-29 09:10:00',
        'updated_at': '2026-05-29 09:10:00',
      },
      {
        'id': 2,
        'invoice_number': 'TRX-20260529-002',
        'total_amount': 37000,
        'amount_paid': 40000,
        'change_amount': 3000,
        'total_hpp': 24500,
        'gross_profit': 12500,
        'status': 'completed',
        'created_at': '2026-05-29 10:25:00',
        'updated_at': '2026-05-29 10:25:00',
      },
      {
        'id': 3,
        'invoice_number': 'TRX-20260529-003',
        'total_amount': 12000,
        'amount_paid': 15000,
        'change_amount': 3000,
        'total_hpp': 9000,
        'gross_profit': 3000,
        'status': 'voided',
        'created_at': '2026-05-29 11:00:00',
        'updated_at': '2026-05-29 11:05:00',
      },
    ];
    for (final t in txs) await db.insert('transactions', t);

    // TRANSACTION_ITEMS — sell_price, hpp_per_unit, subtotal, total_hpp INTEGER; qty INTEGER
    final txItems = <Map<String, dynamic>>[
      {
        'id': 1,
        'transaction_id': 1,
        'product_id': 1,
        'product_name': 'Indomie Goreng',
        'product_type': 'physical',
        'sell_price': 3500,
        'hpp_per_unit': 2500,
        'qty': 2,
        'subtotal': 7000,
        'total_hpp': 5000,
        'created_at': '2026-05-29 09:10:00',
      },
      {
        'id': 2,
        'transaction_id': 1,
        'product_id': 2,
        'product_name': 'Aqua 600ml',
        'product_type': 'physical',
        'sell_price': 4000,
        'hpp_per_unit': 3000,
        'qty': 1,
        'subtotal': 4000,
        'total_hpp': 3000,
        'created_at': '2026-05-29 09:10:00',
      },
      {
        'id': 3,
        'transaction_id': 1,
        'product_id': 6,
        'product_name': 'Fotokopi A4 Hitam Putih',
        'product_type': 'service',
        'sell_price': 500,
        'hpp_per_unit': 0,
        'qty': 11,
        'subtotal': 5500,
        'total_hpp': 0,
        'created_at': '2026-05-29 09:10:00',
      },
      {
        'id': 4,
        'transaction_id': 2,
        'product_id': 1,
        'product_name': 'Indomie Goreng',
        'product_type': 'physical',
        'sell_price': 3500,
        'hpp_per_unit': 2500,
        'qty': 3,
        'subtotal': 10500,
        'total_hpp': 7500,
        'created_at': '2026-05-29 10:25:00',
      },
      {
        'id': 5,
        'transaction_id': 2,
        'product_id': 5,
        'product_name': 'Sabun Lifebuoy',
        'product_type': 'physical',
        'sell_price': 5500,
        'hpp_per_unit': 4000,
        'qty': 3,
        'subtotal': 16500,
        'total_hpp': 12000,
        'created_at': '2026-05-29 10:25:00',
      },
      {
        'id': 6,
        'transaction_id': 2,
        'product_id': 8,
        'product_name': 'Laminating A4',
        'product_type': 'service',
        'sell_price': 3000,
        'hpp_per_unit': 0,
        'qty': 2,
        'subtotal': 6000,
        'total_hpp': 0,
        'created_at': '2026-05-29 10:25:00',
      },
      {
        'id': 7,
        'transaction_id': 2,
        'product_id': 7,
        'product_name': 'Jilid Spiral A4',
        'product_type': 'service',
        'sell_price': 5000,
        'hpp_per_unit': 0,
        'qty': 1,
        'subtotal': 5000,
        'total_hpp': 0,
        'created_at': '2026-05-29 10:25:00',
      },
      {
        'id': 8,
        'transaction_id': 3,
        'product_id': 2,
        'product_name': 'Aqua 600ml',
        'product_type': 'physical',
        'sell_price': 4000,
        'hpp_per_unit': 3000,
        'qty': 3,
        'subtotal': 12000,
        'total_hpp': 9000,
        'created_at': '2026-05-29 11:00:00',
      },
    ];
    for (final ti in txItems) await db.insert('transaction_items', ti);

    // STOCK_DEDUCTIONS — qty_deducted & hpp_per_unit INTEGER
    final deductions = <Map<String, dynamic>>[
      {
        'id': 1,
        'transaction_item_id': 1,
        'batch_id': 1,
        'qty_deducted': 2,
        'hpp_per_unit': 2500,
        'created_at': '2026-05-29 09:10:00',
      },
      {
        'id': 2,
        'transaction_item_id': 2,
        'batch_id': 4,
        'qty_deducted': 1,
        'hpp_per_unit': 3000,
        'created_at': '2026-05-29 09:10:00',
      },
      {
        'id': 3,
        'transaction_item_id': 4,
        'batch_id': 1,
        'qty_deducted': 3,
        'hpp_per_unit': 2500,
        'created_at': '2026-05-29 10:25:00',
      },
      {
        'id': 4,
        'transaction_item_id': 5,
        'batch_id': 7,
        'qty_deducted': 3,
        'hpp_per_unit': 4000,
        'created_at': '2026-05-29 10:25:00',
      },
      {
        'id': 5,
        'transaction_item_id': 8,
        'batch_id': 4,
        'qty_deducted': 3,
        'hpp_per_unit': 3000,
        'created_at': '2026-05-29 11:00:00',
      },
    ];
    for (final sd in deductions) await db.insert('stock_deductions', sd);

    // AUDIT_SESSIONS
    await db.insert('audit_sessions', {
      'id': 1,
      'started_at': '2026-05-29 10:45:00',
      'finished_at': '2026-05-29 11:30:00',
      'status': 'completed',
      'total_products': 5,
      'total_checked': 5,
      'total_skipped': 0,
      'total_discrepancy': 2,
      'total_loss_value': 21000,
      'created_at': '2026-05-29 10:45:00',
    });

    // LOSS_LOGS — modal_per_unit & total_loss INTEGER
    final losses = <Map<String, dynamic>>[
      {
        'id': 1,
        'product_id': 5,
        'batch_id': 7,
        'loss_type': 'expired',
        'qty_lost': 3,
        'modal_per_unit': 4000,
        'total_loss': 12000,
        'incident_date': '2026-05-25 00:00:00',
        'note': 'Kadaluwarsa saat cek stok',
        'source': 'manual',
        'audit_id': null,
        'created_at': '2026-05-25 14:00:00',
      },
      {
        'id': 2,
        'product_id': 2,
        'batch_id': 4,
        'loss_type': 'stolen',
        'qty_lost': 3,
        'modal_per_unit': 3000,
        'total_loss': 9000,
        'incident_date': '2026-05-29 00:00:00',
        'note': 'Kurang saat audit fisik',
        'source': 'audit',
        'audit_id': 1,
        'created_at': '2026-05-29 11:30:00',
      },
    ];
    for (final l in losses) await db.insert('loss_logs', l);

    // CORRECTION_LOGS
    await db.insert('correction_logs', {
      'id': 1,
      'batch_id': 1,
      'product_id': 1,
      'qty_before': 22,
      'qty_after': 20,
      'qty_diff': -2,
      'reason': 'Salah hitung saat input restock awal',
      'created_at': '2026-05-05 14:22:00',
    });

    // AUDIT_ITEMS
    final auditItems = <Map<String, dynamic>>[
      {
        'id': 1,
        'audit_id': 1,
        'product_id': 1,
        'qty_system': 23,
        'qty_physical': 23,
        'qty_diff': 0,
        'status': 'checked',
        'discrepancy_cause': null,
        'resolved': 1,
        'created_at': '2026-05-29 10:50:00',
      },
      {
        'id': 2,
        'audit_id': 1,
        'product_id': 2,
        'qty_system': 20,
        'qty_physical': 17,
        'qty_diff': -3,
        'status': 'checked',
        'discrepancy_cause': 'stolen',
        'resolved': 1,
        'created_at': '2026-05-29 11:00:00',
      },
      {
        'id': 3,
        'audit_id': 1,
        'product_id': 3,
        'qty_system': 0,
        'qty_physical': 0,
        'qty_diff': 0,
        'status': 'checked',
        'discrepancy_cause': null,
        'resolved': 1,
        'created_at': '2026-05-29 11:05:00',
      },
      {
        'id': 4,
        'audit_id': 1,
        'product_id': 4,
        'qty_system': 30,
        'qty_physical': 30,
        'qty_diff': 0,
        'status': 'checked',
        'discrepancy_cause': null,
        'resolved': 1,
        'created_at': '2026-05-29 11:10:00',
      },
      {
        'id': 5,
        'audit_id': 1,
        'product_id': 5,
        'qty_system': 17,
        'qty_physical': 17,
        'qty_diff': 0,
        'status': 'checked',
        'discrepancy_cause': null,
        'resolved': 1,
        'created_at': '2026-05-29 11:15:00',
      },
    ];
    for (final ai in auditItems) await db.insert('audit_items', ai);

    // BACKUP_LOGS
    final backups = <Map<String, dynamic>>[
      {
        'id': 1,
        'type': 'google_drive',
        'trigger': 'auto',
        'status': 'success',
        'file_ref': 'drive_file_id_abc123',
        'file_size': 204800,
        'created_at': '2026-05-29 08:00:00',
      },
      {
        'id': 2,
        'type': 'google_drive',
        'trigger': 'auto',
        'status': 'failed',
        'file_ref': null,
        'file_size': null,
        'created_at': '2026-05-28 08:00:00',
      },
      {
        'id': 3,
        'type': 'google_drive',
        'trigger': 'manual',
        'status': 'success',
        'file_ref': 'drive_file_id_def456',
        'file_size': 204800,
        'created_at': '2026-05-27 14:30:00',
      },
    ];
    for (final bk in backups) await db.insert('backup_logs', bk);

    // SECURITY_LOGS
    final security = <Map<String, dynamic>>[
      {
        'id': 1,
        'event_type': 'unlock_success',
        'method': 'biometric',
        'created_at': '2026-05-29 08:30:00',
      },
      {
        'id': 2,
        'event_type': 'unlock_failed',
        'method': 'pin',
        'created_at': '2026-05-29 08:31:00',
      },
      {
        'id': 3,
        'event_type': 'unlock_success',
        'method': 'pin',
        'created_at': '2026-05-29 08:31:30',
      },
      {
        'id': 4,
        'event_type': 'timeout_locked',
        'method': null,
        'created_at': '2026-05-29 12:00:00',
      },
      {
        'id': 5,
        'event_type': 'unlock_success',
        'method': 'biometric',
        'created_at': '2026-05-29 12:01:00',
      },
    ];
    for (final sec in security) await db.insert('security_logs', sec);

    // NOTIFICATION_LOGS
    final notifications = <Map<String, dynamic>>[
      {
        'id': 1,
        'type': 'low_stock',
        'ref_id': 2,
        'is_read': 1,
        'created_at': '2026-05-29 09:00:00',
      },
      {
        'id': 2,
        'type': 'out_of_stock',
        'ref_id': 3,
        'is_read': 0,
        'created_at': '2026-05-20 10:00:00',
      },
      {
        'id': 3,
        'type': 'backup_failed',
        'ref_id': null,
        'is_read': 1,
        'created_at': '2026-05-28 08:05:00',
      },
      {
        'id': 4,
        'type': 'closing_reminder',
        'ref_id': null,
        'is_read': 0,
        'created_at': '2026-05-29 20:00:00',
      },
    ];
    for (final n in notifications) await db.insert('notification_logs', n);
  }

  // ================================================================
  // PUBLIC QUERY HELPERS
  // ================================================================

  Future<List<Map<String, dynamic>>> getProductStockCatalog() async {
    final db = await instance.database;
    return await db.query('product_stock');
  }

  Future<List<Map<String, dynamic>>> getDailyTransactions(
    String dateString,
  ) async {
    final db = await instance.database;
    return await db.rawQuery(
      """
      SELECT id, invoice_number, total_amount, total_hpp, gross_profit, status,
             strftime('%H:%M', created_at) AS time_only
      FROM   transactions
      WHERE  created_at LIKE ?
      ORDER  BY created_at DESC
    """,
      ['$dateString%'],
    );
  }

  Future<List<Map<String, dynamic>>> getTopProducts(
    String startDate,
    String endDate,
  ) async {
    final db = await instance.database;
    return await db.rawQuery(
      """
      SELECT product_name AS name,
             SUM(qty) || ' ' || (SELECT unit FROM products WHERE id = ti.product_id) AS qty,
             'Rp ' || SUM(subtotal) AS total
      FROM   transaction_items ti
      WHERE  created_at BETWEEN ? AND ?
      GROUP  BY product_id
      ORDER  BY SUM(subtotal) DESC
      LIMIT  3
    """,
      [startDate, endDate],
    );
  }

  Future<void> simpanTransaksiCepat(int totalNominal) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      final now = DateTime.now();
      final invoiceNumber =
          "TRX-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}"
          "-${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}";
      final int transactionId = await txn.insert('transactions', {
        'invoice_number': invoiceNumber,
        'total_amount': totalNominal,
        'amount_paid': totalNominal,
        'change_amount': 0,
        'total_hpp': 0,
        'gross_profit': totalNominal,
        'status': 'completed',
      });
      await txn.insert('transaction_items', {
        'transaction_id': transactionId,
        'product_id': null,
        'product_name': 'Manual / Transaksi Cepat',
        'product_type': 'service',
        'sell_price': totalNominal,
        'hpp_per_unit': 0,
        'qty': 1,
        'subtotal': totalNominal,
        'total_hpp': 0,
      });
    });
  }

  Future<void> simpanTransaksiLengkap(
    int totalNominal,
    List<Map<String, dynamic>> keranjang,
  ) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      final now = DateTime.now();
      final invoiceNumber =
          "TRX-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}"
          "-${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}";
      final int totalHpp = keranjang.fold(
        0,
        (sum, item) => sum + ((item['total_hpp'] as int?) ?? 0),
      );
      final int transactionId = await txn.insert('transactions', {
        'invoice_number': invoiceNumber,
        'total_amount': totalNominal,
        'amount_paid': totalNominal,
        'change_amount': 0,
        'total_hpp': totalHpp,
        'gross_profit': totalNominal - totalHpp,
        'status': 'completed',
      });
      for (final item in keranjang) {
        await txn.insert('transaction_items', {
          'transaction_id': transactionId,
          'product_id': item['product_id'],
          'product_name': item['product_name'],
          'product_type': item['product_type'] ?? 'physical',
          'sell_price': item['sell_price'],
          'hpp_per_unit': item['hpp_per_unit'] ?? 0,
          'qty': item['qty'],
          'subtotal': item['subtotal'],
          'total_hpp': item['total_hpp'] ?? 0,
        });
      }
    });
  }

  // ================================================================
  // DEBUG HELPER
  // ================================================================
  Future<void> cekIsiTabelTransaksi() async {
    final db = await instance.database;
    final now = DateTime.now();
    final hariIni =
        "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
    final bulanIni = "${now.year}-${now.month.toString().padLeft(2, '0')}";

    final all = await db.query('transactions', orderBy: 'created_at DESC');
    debugPrint("📋 TOTAL TRANSACTIONS: ${all.length}");
    for (final row in all) {
      debugPrint(
        "   • [${row['id']}] ${row['invoice_number']} | Rp ${row['total_amount']} | ${row['status']}",
      );
    }

    final hari = await db.rawQuery(
      "SELECT * FROM transactions WHERE strftime('%Y-%m-%d', created_at) = ? ORDER BY created_at DESC",
      [hariIni],
    );
    debugPrint("📅 HARI INI ($hariIni): ${hari.length} trx");

    final summary = await db.rawQuery(
      "SELECT COUNT(*) AS t, COALESCE(SUM(total_amount),0) AS o, COALESCE(SUM(gross_profit),0) AS u "
      "FROM transactions WHERE strftime('%Y-%m', created_at) = ? AND status = 'completed'",
      [bulanIni],
    );
    debugPrint(
      "📊 BULAN INI: ${summary.first['t']} trx | Omzet Rp ${summary.first['o']} | Untung Rp ${summary.first['u']}",
    );
  }

  /// Cari produk FMCG untuk autocomplete/typeahead.
  /// Otomatis mendeteksi apakah produk itu sudah ada di toko (products)
  /// berdasarkan barcode yang sama.
  Future<List<Map<String, dynamic>>> getFmcgProducts({
    String keyword = "",
  }) async {
    final db = await instance.database;

    String sql = '''
    SELECT 
      fc.id,
      fc.name,
      fc.barcode,
      fc.category_id,
      fc.unit,
      fc.manufacturer,
      CASE WHEN p.id IS NOT NULL THEN 1 ELSE 0 END AS is_already_exist,
      p.id   AS existing_product_id,
      p.name AS existing_product_name
    FROM fmcg_catalog fc
    LEFT JOIN products p 
      ON p.barcode = fc.barcode AND p.is_active = 1
    WHERE 1=1
  ''';

    final List<dynamic> args = [];
    if (keyword.isNotEmpty) {
      sql += " AND (fc.name LIKE ? OR fc.barcode LIKE ?)";
      args.addAll(['%$keyword%', '%$keyword%']);
    }

    sql += " ORDER BY fc.name ASC LIMIT 100";
    return await db.rawQuery(sql, args);
  }

  /// Cari satu produk FMCG berdasarkan barcode hasil scan.
  /// Dipakai untuk autofill form tambah produk.
  Future<Map<String, dynamic>?> getFmcgProductByBarcode(String barcode) async {
    final db = await instance.database;

    String sql = '''
    SELECT 
      fc.id,
      fc.name,
      fc.barcode,
      fc.category_id,
      fc.unit,
      fc.manufacturer,
      CASE WHEN p.id IS NOT NULL THEN 1 ELSE 0 END AS is_already_exist,
      p.id   AS existing_product_id,
      p.name AS existing_product_name
    FROM fmcg_catalog fc
    LEFT JOIN products p 
      ON p.barcode = fc.barcode AND p.is_active = 1
    WHERE fc.barcode = ?
    LIMIT 1
  ''';

    final result = await db.rawQuery(sql, [barcode]);
    return result.isNotEmpty ? result.first : null;
  }

  Future<List<Map<String, dynamic>>> getCategories() async {
    final db = await instance.database;
    // Mengambil semua kategori dan mengurutkannya berdasarkan ID
    return await db.query('categories', orderBy: 'id ASC');
  }

  Future<Map<String, dynamic>?> getProductRestockData(int productId) async {
    final db = await instance.database;

    // 1. Ambil data stok dasar dari View
    final stockInfoList = await db.query(
      'product_stock',
      where: 'id = ?',
      whereArgs: [productId],
    );

    if (stockInfoList.isEmpty) return null;
    final pInfo = stockInfoList.first;

    // 2. Ambil harga modal terakhir dari batch terbaru
    final batchInfoList = await db.query(
      'stock_batches',
      columns: ['purchase_price'],
      where: 'product_id = ?',
      orderBy: 'received_at DESC',
      limit: 1,
    );

    // 3. Gabungkan dan kembalikan ke Controller
    return {
      ...pInfo, // Membawa stock_qty, active_batch_count, sell_price, dll
      'last_purchase_price': batchInfoList.isNotEmpty
          ? batchInfoList.first['purchase_price']
          : 0,
    };
  }
}
