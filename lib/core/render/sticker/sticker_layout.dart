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
  required String layoutId,
  required int seed,
  required double w,
  required double h,
  required double shortSide,
  Rect? keepClear,
}) {
  // Override posisi per layout (`stickers.positions[layout.id]`): daftar
  // stiker layout itu persis entri JSON, tanpa Random. Tanpa kunci itu
  // jalur lama dipakai apa adanya.
  final override = _parsePositions(
    stickers,
    layoutId,
    w,
    h,
    shortSide,
    keepClear,
  );
  if (override != null) return override;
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

/// Daftar stiker override untuk [layoutId], atau null bila tidak ada.
///
/// `stickers.positions[layoutId]` menggantikan SELURUH daftar stiker layout
/// itu: `density`/`max` diabaikan dan tidak ada `Random` di jalur ini.
/// `x`/`y` = fraksi kanvas 0..1 (titik pusat, di-clamp), `size` = fraksi
/// `shortSide` (default `minSize`), `rotation` = derajat (bukan range acak
/// `stickers.rotation`). Entri tanpa `shape`/`asset` mengambil payload dari
/// `items` secara deterministis per indeks (`i % items.length`); `shape`
/// eksplisit harus ada di pool `items`. Entri tanpa payload valid dilewati;
/// hasil kosong -> null (jalur lama).
List<PlacedSticker>? _parsePositions(
  Map stickers,
  String layoutId,
  double w,
  double h,
  double shortSide,
  Rect? keepClear,
) {
  final pos = stickers['positions'];
  if (pos is! Map) return null;
  final list = pos[layoutId];
  if (list is! List || list.isEmpty) return null;
  final items = stickers['items'] as List? ?? const [];
  final minSize = ((stickers['minSize'] as num?)?.toDouble() ?? 0.08);
  final out = <PlacedSticker>[];
  for (var i = 0; i < list.length; i++) {
    final e = list[i];
    if (e is! Map) continue;
    final x = e['x'], y = e['y'];
    if (x is! num || y is! num) continue;
    final item = items.isEmpty ? null : items[i % items.length];
    final fallback = item is Map ? item : null;
    final entryShape = e['shape'] is String ? e['shape'] as String : null;
    final entryAsset = e['asset'] is String ? e['asset'] as String : null;
    // Payload eksplisit harus ada di pool `items`: nama `shape` yang dipakai
    // skin itu, atau `asset` yang benar-benar dimuat `resolveStickerAssets`.
    final knownShape =
        entryShape != null &&
        items.any((it) => it is Map && it['shape'] == entryShape);
    final knownAsset =
        entryAsset != null &&
        items.any((it) => it is Map && it['asset'] == entryAsset);
    final String? shape;
    final String? asset;
    if (e.containsKey('shape') || e.containsKey('asset')) {
      if (!knownShape && !knownAsset) continue;
      shape = knownShape ? entryShape : null;
      asset = knownAsset ? entryAsset : null;
    } else {
      shape = fallback?['shape'] as String?;
      asset = fallback?['asset'] as String?;
      if (shape == null && asset == null) continue;
    }
    final rawSize = (e['size'] as num?)?.toDouble() ?? minSize;
    final size = (rawSize > 0 ? rawSize : minSize) * shortSide;
    final rot = ((e['rotation'] as num?)?.toDouble() ?? 0) * pi / 180;
    final halfExtent =
        size * 0.5 * (sin(rot.abs()).abs() + cos(rot.abs()).abs());
    final p = _clampToCanvas(
      _keepClear(
        Offset(x.clamp(0.0, 1.0) * w, y.clamp(0.0, 1.0) * h),
        keepClear,
        w,
        h,
        halfExtent,
      ),
      w,
      h,
      halfExtent,
    );
    out.add(
      PlacedSticker(
        rect: Rect.fromCenter(center: p, width: size, height: size),
        rotation: rot,
        shape: shape,
        asset: asset,
        color: parseHex(
          e['color'] as String? ?? fallback?['color'] as String?,
          Colors.white,
        ),
      ),
    );
  }
  return out.isEmpty ? null : out;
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
