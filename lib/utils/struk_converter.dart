// Lokasi file: lib/utils/struk_converter.dart

import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:flutter_svg/flutter_svg.dart';

class StrukConverter {
  /// Mengubah String XML SVG menjadi data biner gambar mentah berformat PNG
  static Future<Uint8List?> konversiSvgKeByte(String svgString, int width, int height) async {
    try {
      // 1. Membaca instruksi string SVG menggunakan Vector Graphics (vg) loader
      final PictureInfo pictureInfo = await vg.loadPicture(
        SvgStringLoader(svgString),
        null, // context tidak dibutuhkan untuk rendering offline
      );

      // 2. Mengunci Picture hasil goresan menjadi objek raster Image (Piksel)
      final ui.Image image = await pictureInfo.picture.toImage(width, height);

      // 3. Mengkonversi objek Image menjadi ByteData berformat hitam-putih / PNG
      final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);

      // 4. Membuang resource image dari memori (Garbage Collection)
      image.dispose();
      pictureInfo.picture.dispose();

      // Mengembalikan wujud array byte (Uint8List)
      return byteData?.buffer.asUint8List();
    } catch (e) {
      print("ERROR KONVERSI SVG: $e");
      return null;
    }
  }
}