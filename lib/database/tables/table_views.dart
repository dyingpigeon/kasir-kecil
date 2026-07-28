import 'package:sqflite/sqflite.dart';

class TableViews {
  static Future<void> create(Database db) async {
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
      p.inventory_method,                                           -- ← tambah ini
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
  }
}
