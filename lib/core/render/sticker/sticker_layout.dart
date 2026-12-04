import 'dart:math';

import 'package:flutter/material.dart';

import '../../catalogue/models.dart';
import 'sticker_model.dart';

/// Penempatan stiker deterministik per skin+template (seeded PRNG): zona
/// sudut dengan jitter, dibatasi `max`, ukuran dalam fraksi min/max.
///
/// Pusat stiker menempel di margin kanvas seperti app asli: ia boleh menimpa
/// garis frame slot, dan hanya [keepClear] (rect caption) yang dijaga —
/// terukur pada capture app asli, pusat stiker berada di 10..66 dari 600
/// unit design, yaitu di tepi kanvas.
List<PlacedSticker> placeStickers({
  required List items,
  required Map stickers,
  required int seed,
  required double w,
  required double h,
  required double shortSide,
  Rect? keepClear,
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
    final size = (minSize + rnd.nextDouble() * (maxSize - minSize)) * shortSide;
    final zone = zones[i % zones.length];
    final cx = (zone[0] + (rnd.nextDouble() - 0.5) * 0.1) * w;
    final cy = (zone[1] + (rnd.nextDouble() - 0.5) * 0.1) * h;
    final p = _keepClear(
      Offset(cx.clamp(0.0, w), cy.clamp(0.0, h)),
      keepClear,
      w,
      h,
    );
    out.add(
      PlacedSticker(
        rect: Rect.fromCenter(center: p, width: size, height: size),
        rotation: (rnd.nextDouble() * 2 - 1) * rotMax,
        shape: item['shape'] as String?,
        asset: item['asset'] as String?,
        color: parseHex(item['color'] as String?, Colors.white),
      ),
    );
  }
  return out;
}

/// Center moved to the nearest canvas-edge anchor when it lands on the
/// caption.
///
/// The anchors are the four corners and the four edge midpoints.
/// Bounded and deterministic: at most 8 candidates, no iteration.
Offset _keepClear(Offset c, Rect? keepClear, double w, double h) {
  if (keepClear == null || !keepClear.contains(c)) return c;
  final anchors = [
    for (final ax in [0.0, w / 2, w])
      for (final ay in [0.0, h / 2, h])
        if (!(ax == w / 2 && ay == h / 2)) Offset(ax, ay),
  ].where((a) => !keepClear.contains(a)).toList();
  if (anchors.isEmpty) return c;
  anchors.sort(
    (a, b) => (a - c).distanceSquared.compareTo((b - c).distanceSquared),
  );
  return anchors.first;
}
