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
  /// Slot rects (px). Sticker centers are kept out of them: the original
  /// scatters them on the canvas margin, never over a photo window.
  List<Rect> slotRects = const [],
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
    var cx = (zone[0] + (rnd.nextDouble() - 0.5) * 0.1) * w;
    var cy = (zone[1] + (rnd.nextDouble() - 0.5) * 0.1) * h;
    if (slotRects.isNotEmpty) {
      // Half the sticker stays inside the canvas at the edge, like the
      // original: stickers hug the border, they are not cut in half.
      final p = _outOfSlots(Offset(cx, cy), slotRects, w, h, size / 2);
      cx = p.dx;
      cy = p.dy;
    }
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

/// Center moved to the nearest canvas-edge anchor when it lands on a slot.
///
/// The anchors are the four corners and the four edge midpoints, inset by the
/// sticker's own half size so a sticker hugs the border without being cut.
/// Bounded and deterministic: at most 8 candidates, no iteration.
Offset _outOfSlots(
    Offset c, List<Rect> slots, double w, double h, double inset) {
  final p = Offset(c.dx.clamp(inset, w - inset), c.dy.clamp(inset, h - inset));
  if (!slots.any((s) => s.contains(p))) return p;
  final anchors = [
    for (final ax in [inset, w / 2, w - inset])
      for (final ay in [inset, h / 2, h - inset])
        if (!(ax == w / 2 && ay == h / 2)) Offset(ax, ay),
  ].where((a) => !slots.any((s) => s.contains(a))).toList();
  if (anchors.isEmpty) return p;
  anchors.sort((a, b) => (a - p).distanceSquared.compareTo(
      (b - p).distanceSquared));
  return anchors.first;
}
