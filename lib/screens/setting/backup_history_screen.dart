import 'package:flutter/material.dart';

class BackupHistoryScreen extends StatelessWidget {
  const BackupHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final backgroundColor = const Color(0xFF1E1E26);
    final cardColor = const Color(0xFF2A2A36);

    // Data dummy simulasi mockup Anda
    final List<Map<String, String>> historyData = [
      {
        'title': 'Backup otomatis',
        'time': '29 Mei - 08:00',
        'status': 'Berhasil',
      },
      {'title': 'Backup otomatis', 'time': '28 Mei - 20:00', 'status': 'Gagal'},
      {
        'title': 'Backup manual',
        'time': '27 Mei - 14:30',
        'status': 'Berhasil',
      },
      {
        'title': 'Backup otomatis',
        'time': '27 Mei - 08:00',
        'status': 'Berhasil',
      },
    ];

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text(
          'Riwayat Backup',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: backgroundColor,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Expanded(
              child: ListView.separated(
                itemCount: historyData.length,
                separatorBuilder: (context, index) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final item = historyData[index];
                  bool isSuccess = item['status'] == 'Berhasil';

                  return Card(
                    color: cardColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item['title']!,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item['time']!,
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isSuccess
                                  ? Colors.green.withOpacity(0.2)
                                  : Colors.red.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              item['status']!,
                              style: TextStyle(
                                color: isSuccess ? Colors.green : Colors.red,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            // BANNER DOKUMENTASI UNTUK ERROR 28 MEI
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(
                  0xFFFFF4E5,
                ), // Banner krem muda seperti mockup
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                '28 Mei gagal karena tidak ada koneksi internet. Sistem otomatis coba lagi di jadwal berikutnya.',
                style: TextStyle(color: Color(0xFF663C00), fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
