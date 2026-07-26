import 'package:sqflite/sqflite.dart';

class SeedAudit {
  static Future<void> run(Database db) async {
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
  }
}
