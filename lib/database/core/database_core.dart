import 'package:kasir_kecil/database/seeds/seed_categories.dart';
import 'package:kasir_kecil/database/seeds/seed_fmcg_catalog.dart';
import 'package:kasir_kecil/database/seeds/seed_payment_methods.dart';
import 'package:kasir_kecil/database/seeds/seed_settings.dart';
import 'package:kasir_kecil/database/tables/table_daily_sessions.dart';
import 'package:kasir_kecil/database/tables/table_payment_methods.dart';
import 'package:kasir_kecil/database/tables/table_transaction_correction_logs.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'database_constants.dart';

/// Import semua tabel
import '../tables/table_app_settings.dart';
import '../tables/table_categories.dart';
import '../tables/table_fmcg_catalog.dart';
import '../tables/table_products.dart';
import '../tables/table_barcode_aliases.dart';
import '../tables/table_product_notes.dart';
import '../tables/table_stock_batches.dart';
import '../tables/table_transactions.dart';
import '../tables/table_transaction_items.dart';
import '../tables/table_stock_deductions.dart';
import '../tables/table_loss_logs.dart';
import '../tables/table_correction_logs.dart';
import '../tables/table_audit_sessions.dart';
import '../tables/table_audit_items.dart';
import '../tables/table_daily_closings.dart';
import '../tables/table_backup_logs.dart';
import '../tables/table_security_logs.dart';
import '../tables/table_notification_logs.dart';
import '../tables/table_views.dart';

/// Import seed runner
// import '../seeds/seed_runner.dart';

class DatabaseCore {
  DatabaseCore._();
  static final DatabaseCore instance = DatabaseCore._();

  static Database? _database;

  /// Getter database dengan pengecekan koneksi aktif
  Future<Database> get database async {
    if (_database != null && _database!.isOpen) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final String path = join(
      await getDatabasesPath(),
      DatabaseConstants.databaseName,
    );

    return await openDatabase(
      path,
      version: DatabaseConstants.databaseVersion,
      onCreate: _onCreate,
      onConfigure: _onConfigure,
    );
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onCreate(Database db, int version) async {
    // ===============================================
    // Buat semua tabel
    // ===============================================
    await TableAppSettings.create(db);
    await TableCategories.create(db);
    await TableFmcgCatalog.create(db);
    await TableProducts.create(db);
    await TableBarcodeAliases.create(db);
    await TableProductNotes.create(db);
    await TableStockBatches.create(db);
    await PaymentMethods.create(db);
    await TableDailySessions.create(db);
    await TableTransactions.create(db);
    await TableTransactionItems.create(db);
    await TableStockDeductions.create(db);
    await TableLossLogs.create(db);
    await TableCorrectionLogs.create(db);
    await TableTransactionCorrectionLogs.create(db);
    await TableAuditSessions.create(db);
    await TableAuditItems.create(db);
    await TableDailyClosings.create(db);
    await TableBackupLogs.create(db);
    await TableSecurityLogs.create(db);
    await TableNotificationLogs.create(db);

    // ===============================================
    // Buat semua view
    // ===============================================
    await TableViews.create(db);

    // ===============================================
    // Jalankan seeder
    // ===============================================
    // await SeedRunner.run(db);
    await SeedSettings.run(db);
    await SeedCategories.run(db);
    await SeedFmcgCatalog.run(db);
    await SeedPaymentMethods.run(db);
  }

  // ===============================================================
  // MANAJEMEN KONEKSI UNTUK PROSES RESTORE DATABASE
  // ===============================================================

  /// Menutup koneksi database aktif & mengosongkan variabel instance
  Future<void> closeDatabase() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }

  /// Membuka kembali koneksi baru setelah file database ditimpa
  Future<Database> reinitDatabase() async {
    await closeDatabase();
    return await database;
  }
}
