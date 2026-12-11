import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/catalogue/catalogue_repository.dart';
import '../../core/catalogue/models.dart';

/// Artwork strip asli katalog (`assets/templates/strips`, design 600×1800).
/// Dipakai sebagai wajah kartu ring: tiap kartu mengambil satu *band*
/// landscape 4:3 dari artwork, jadi 4 artwork memberi 14 wajah berbeda.
const ringArtAssets = <String>[
  'assets/templates/strips/dear_diary.webp',
  'assets/templates/strips/happy_halloween.webp',
  'assets/templates/strips/little_moments.webp',
  'assets/templates/strips/polka_day.webp',
];

/// Decode semua artwork sekali (targetWidth 320 cukup untuk kartu ~70 px).
/// Aset yang gagal dilewati; painter punya jalur kartu warna.
Future<List<ui.Image>> loadRingArt() async {
  final out = <ui.Image>[];
  for (final path in ringArtAssets) {
    try {
      final data = await rootBundle.load(path);
      final codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(),
        targetWidth: 360,
      );
      out.add((await codec.getNextFrame()).image);
    } catch (_) {
      // lewati: kartu jatuh ke jalur warna
    }
  }
  return out;
}

/// Pemegang artwork: muat sekali, kabari lewat [onReady] (hasil boleh kosong).
class RingArtCache {
  List<ui.Image> images = const [];
  bool ready = false;

  Future<void> load(VoidCallback onReady) async {
    images = await loadRingArt();
    ready = true;
    onReady();
  }
}

/// Wajah satu kartu ring: artwork strip + band crop + palet skin.
class RingFace {
  final LayoutTemplate template;

  /// Indeks artwork di [ringArtAssets] / hasil [loadRingArt].
  final int art;

  /// Awal jendela crop vertikal (0..1) di artwork.
  final double band;
  final Color paper;
  final Color accent;

  const RingFace({
    required this.template,
    required this.art,
    required this.band,
    required this.paper,
    required this.accent,
  });

  /// Warna "foto" slot ke-[i] untuk jalur fallback (tanpa artwork).
  Color slot(int i) {
    final base = HSVColor.fromColor(accent);
    return base
        .withHue((base.hue + i * 31) % 360)
        .withSaturation((base.saturation * 0.6 + 0.35).clamp(0.0, 1.0))
        .withValue((0.55 + (i % 3) * 0.12).clamp(0.0, 1.0))
        .toColor();
  }

  /// Versi abu-abu (helix/terowongan) dan gelap karena jarak.
  Color slotShaded(int i, double saturation, double near) {
    final c = slot(i);
    final gray = Color.lerp(c, const Color(0xFF101010), 0.9)!;
    final tinted = Color.lerp(gray, c, saturation)!;
    return Color.lerp(const Color(0xFF101010), tinted, 0.45 + 0.55 * near)!;
  }
}

/// Skor "berwarna": latar skin yang jelas berwarna, bukan kertas putih.
double _colorScore(SkinDef s) {
  if (s.id == 'plain') return -1;
  final bg = HSVColor.fromColor(s.background);
  final warmth = 1 - (bg.value - 0.5).abs();
  return bg.saturation * 1.6 + warmth * 0.4;
}

/// 14 wajah UNIK: artwork strip bergilir dengan band crop berbeda,
/// template tersebar sepanjang katalog, palet dari skin paling berwarna.
List<RingFace> ringFaces(Catalogue catalogue, {int count = 8}) {
  final templates = catalogue.templates;
  if (templates.isEmpty) return const [];
  final skins = [
    for (final s in catalogue.skins)
      if (_colorScore(s) >= 0) s,
  ]..sort((a, b) => _colorScore(b).compareTo(_colorScore(a)));
  final n = count.clamp(1, templates.length);
  return [
    for (var i = 0; i < n; i++)
      RingFace(
        template: templates[(i * templates.length) ~/ n],
        art: i % ringArtAssets.length,
        // Band bergeser tiap kartu: 0.00 … 1.00 di sepanjang strip.
        band: 0.0,
        paper: skins.isEmpty
            ? const Color(0xFFEFE7DA)
            : skins[i % skins.length].background,
        accent: skins.isEmpty
            ? const Color(0xFFF0A35E)
            : skins[i % skins.length].accent,
      ),
  ];
}
