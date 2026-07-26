import 'package:sqflite/sqflite.dart';

class SeedOther {
  static Future<void> run(Database db) async {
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
    final notifications = <Map<String, dynamic>>[
      {
        'id': 1,
        'type': 'low_stock',
        'title': 'Stok Menipis',
        'message': 'Stok produk ini hampir habis. Segera lakukan restock.',
        'ref_id': 2,
        'is_read': 1,
        'created_at': '2026-05-29 09:00:00',
      },
      {
        'id': 2,
        'type': 'out_of_stock',
        'title': 'Stok Habis',
        'message': 'Produk telah habis terjual. Harap cek inventaris.',
        'ref_id': 3,
        'is_read': 0,
        'created_at': '2026-05-20 10:00:00',
      },
      {
        'id': 3,
        'type': 'backup_failed',
        'title': 'Backup Gagal',
        'message': 'Sistem gagal melakukan pencadangan data otomatis.',
        'ref_id': null,
        'is_read': 1,
        'created_at': '2026-05-28 08:05:00',
      },
      {
        'id': 4,
        'type': 'closing_reminder',
        'title': 'Pengingat Tutup Kasir',
        'message':
            'Jangan lupa untuk melakukan rekapitulasi tutup kasir hari ini.',
        'ref_id': null,
        'is_read': 0,
        'created_at': '2026-05-29 20:00:00',
      },
    ];

    for (final n in notifications) {
      await db.insert('notification_logs', n);
    }
  }
}
