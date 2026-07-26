// lib/database/seeds/seed_runner.dart

import 'package:sqflite/sqflite.dart';
import 'seed_settings.dart';
import 'seed_categories.dart';
import 'seed_fmcg_catalog.dart';
import 'seed_products.dart';
import 'seed_stock_batches.dart';
import 'seed_transactions.dart';
import 'seed_transaction_items.dart';
import 'seed_audit.dart';
import 'seed_other.dart';

class SeedRunner {
  static Future<void> run(Database db) async {
    await SeedSettings.run(db);
    await SeedCategories.run(db);
    await SeedFmcgCatalog.run(db);
    await SeedProducts.run(db);
    await SeedTransactions.run(db); // transactions dulu
    await SeedTransactionItems.run(db); // ← tambahkan di sini
    await SeedStockBatches.run(db); // baru stock_batches + deductions
    await SeedAudit.run(db);
    await SeedOther.run(db);
  }
}
