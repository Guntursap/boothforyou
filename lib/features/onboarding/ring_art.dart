import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// "Foto" kartu ring = artwork strip asli katalog
/// (`assets/templates/strips`, 600×1800 design). Katalog belum punya foto
/// pengguna, jadi strip ber-artwork ini yang dipakai bergilir.
const ringArtAssets = <String>[
  'assets/templates/strips/dear_diary.webp',
  'assets/templates/strips/happy_halloween.webp',
  'assets/templates/strips/little_moments.webp',
  'assets/templates/strips/polka_day.webp',
];

/// Decode semua artwork sekali. Aset yang gagal dilewati; painter punya
/// jalur kartu warna, jadi ring tetap terisi.
Future<List<ui.Image>> loadRingArt() async {
  final out = <ui.Image>[];
  for (final path in ringArtAssets) {
    try {
      final data = await rootBundle.load(path);
      final codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(),
        targetWidth: 320,
      );
      out.add((await codec.getNextFrame()).image);
    } catch (_) {
      // lewati: kartu jatuh ke jalur warna
    }
  }
  return out;
}
