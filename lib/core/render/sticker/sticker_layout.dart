import 'dart:math';

import 'package:flutter/material.dart';

import '../../catalogue/models.dart';
import 'sticker_model.dart';

/// Pusat stiker menempel di margin kanvas absolut seperti app asli: medan
/// ukur `ref_layouts` (10 layout) menaruh pusat blob pada 10..18 unit design
/// dari tepi untuk kanvas 600 (`margin/shortSide` = 0,02). Stiker boleh
/// menimpa garis frame slot; hanya [keepClear] (rect caption) yang dijaga.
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
  // 8 anchor: 4 sudut + 4 tengah tepi, urutan tetap per stiker (`i % 8`).
  const dirs = [
    [0, 0],
    [1, 0],
    [0, 1],
    [1, 1],
    [0.5, 0],
    [0.5, 1],
    [0, 0.5],
    [1, 0.5],
  ];
  final m = 0.02 * shortSide;
  final out = <PlacedSticker>[];
  for (var i = 0; i < count; i++) {
    final item = items[rnd.nextInt(items.length)] as Map;
    final size = (minSize + rnd.nextDouble() * (maxSize - minSize)) * shortSide;
    final dir = dirs[i % dirs.length];
    final cx = [m, w / 2, w - m][(dir[0] * 2).round()];
    final cy = [m, h / 2, h - m][(dir[1] * 2).round()];
    final halfExtent = size * 0.5 * (sin(rotMax).abs() + cos(rotMax).abs());
    final p = _keepClear(
      Offset(
        (cx + (rnd.nextDouble() - 0.5) * m).clamp(0.0, w),
        (cy + (rnd.nextDouble() - 0.5) * m).clamp(0.0, h),
      ),
      keepClear,
      w,
      h,
      halfExtent,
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
/// The anchors are the four corners and the four edge midpoints, inset by
/// [halfExtent] so a moved sticker stays fully on the canvas (a big sticker
/// at the bare corner used to hang half outside). Bounded and deterministic:
/// at most 8 candidates, no iteration.
Offset _keepClear(
  Offset c,
  Rect? keepClear,
  double w,
  double h,
  double halfExtent,
) {
  if (keepClear == null || !keepClear.contains(c)) {
    return _clampToCanvas(c, w, h, halfExtent);
  }
  final xs = [halfExtent, w / 2, w - halfExtent];
  final ys = [halfExtent, h / 2, h - halfExtent];
  final anchors = [
    for (final ax in xs)
      for (final ay in ys)
        if (!(ax == w / 2 && ay == h / 2)) Offset(ax, ay),
  ].where((a) => !keepClear.contains(a)).toList();
  if (anchors.isEmpty) return _clampToCanvas(c, w, h, halfExtent);
  anchors.sort(
    (a, b) => (a - c).distanceSquared.compareTo((b - c).distanceSquared),
  );
  return _clampToCanvas(anchors.first, w, h, halfExtent);
}

Offset _clampToCanvas(Offset p, double w, double h, double halfExtent) {
  final hx = w < 2 * halfExtent ? w / 2 : halfExtent;
  final hy = h < 2 * halfExtent ? h / 2 : halfExtent;
  return Offset(p.dx.clamp(hx, w - hx), p.dy.clamp(hy, h - hy));
}
