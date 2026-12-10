import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// Sumber gambar layer/tile. Widget hanya panggil [load]; IO + cache
/// milik implementasi ini, bukan `State` widget.
///
/// Konvensi path: semua aset skin bundled, prefix `assets/` (langsung
/// `rootBundle`). Tidak ada jalur jaringan.
abstract class AssetImageLoader {
  Future<ui.Image?> load(String path);
  void clear();
}

Future<ui.Image> decodeUiImage(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  return (await codec.getNextFrame()).image;
}

/// Loader bundled-only. Dipakai tile skin dan semua layer template.
class BundledImageLoader implements AssetImageLoader {
  const BundledImageLoader();

  @override
  Future<ui.Image?> load(String path) async {
    try {
      final data = await rootBundle.load(path);
      return await decodeUiImage(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    } catch (_) {
      return null;
    }
  }

  @override
  void clear() {}
}
