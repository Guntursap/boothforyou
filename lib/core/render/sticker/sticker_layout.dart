import 'dart:math';

import 'package:flutter/material.dart';

import '../../catalogue/models.dart';
import 'sticker_model.dart';

/// Penempatan stiker deterministik per skin+template (seeded PRNG): zona
/// sudut dengan jitter, dibatasi `max`, ukuran dalam fraksi min/max.
List<PlacedSticker> placeStickers({
  required List items,
  required Map stickers,
  required int seed,
  required double w,
  required double h,
  required double shortSide,
}) {
  final rnd = Random(seed);
  final max = ((stickers['max'] as num?)?.toInt() ?? 8);
  final density = ((stickers['density'] as num?)?.toDouble() ?? 1.0);
  final minSize = ((stickers['minSize'] as num?)?.toDouble() ?? 0.08);
  final maxSize = ((stickers['maxSize'] as num?)?.toDouble() ?? 0.16);
  final rotMax =
      (((stickers['rotation'] as num?)?.toDouble() ?? 14) * pi / 180);
  final count = min(max, 4 + (density * 3).round());
  // Corner-biased anchor zones keep the strip center readable.
  const zones = [
    [0.06, 0.04],
    [0.86, 0.04],
    [0.06, 0.88],
    [0.86, 0.88],
    [0.46, 0.02],
    [0.46, 0.93],
    [0.02, 0.46],
    [0.9, 0.46],
  ];
  final out = <PlacedSticker>[];
  for (var i = 0; i < count; i++) {
    final item = items[rnd.nextInt(items.length)] as Map;
    final size =
        (minSize + rnd.nextDouble() * (maxSize - minSize)) * shortSide;
    final zone = zones[i % zones.length];
    final cx = (zone[0] + (rnd.nextDouble() - 0.5) * 0.1) * w;
    final cy = (zone[1] + (rnd.nextDouble() - 0.5) * 0.1) * h;
    out.add(PlacedSticker(
      rect: Rect.fromCenter(
          center: Offset(cx, cy), width: size, height: size),
      rotation: (rnd.nextDouble() * 2 - 1) * rotMax,
      shape: item['shape'] as String?,
      asset: item['asset'] as String?,
      color: parseHex(item['color'] as String?, Colors.white),
    ));
  }
  return out;
}
