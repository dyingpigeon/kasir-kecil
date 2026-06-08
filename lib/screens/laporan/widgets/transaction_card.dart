import 'package:flutter/material.dart';


// ==========================================
// KARTU TRANSAKSI
// ==========================================
class TransactionCard extends StatelessWidget {
  final Map<String, dynamic> trx;

  const TransactionCard({super.key, required this.trx});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    Color tagBgColor = Colors.white10;
    Color tagTextColor = Colors.white70;
    if (trx['status'] == 'lunas') {
      tagBgColor = const Color(0xFF1B3A20);
      tagTextColor = const Color(0xFFA5D6A7);
    } else if (trx['status'] == 'void') {
      tagBgColor = const Color(0xFF3A1B1B);
      tagTextColor = Colors.redAccent;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                trx['id'],
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                "${trx['time']} - ${trx['desc']}",
                style: const TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                trx['total'],
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: tagBgColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  trx['status'],
                  style: TextStyle(
                    color: tagTextColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
