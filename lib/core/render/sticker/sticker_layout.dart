import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../catalogue/models.dart';
import 'sticker_model.dart';

/// Pusat stiker menempel di margin kanvas absolut seperti app asli: medan
/// ukur `ref_layouts` (10 layout) menaruh pusat blob pada 10..18 unit design
/// dari tepi untuk kanvas 600 (`margin/shortSide` = 0,02). Stiker boleh
/// menimpa garis frame slot; hanya [keepClear] (rect caption) yang dijaga.
List<PlacedSticker> placeStickers({
  required List items,
  required Map stickers,
  required List slots,
  required int seed,
  required double w,
  required double h,
  required double shortSide,
  Rect? keepClear,
}) {
  // Slot stiker layout (`stickerSlots`): daftar stiker layout itu persis
  // slot-slotnya, untuk semua skin; tiap slot mengambil payload `items`
  // skin secara deterministis (i % items.length). Tanpa slot, jalur lama.
  final slotted = _placeFromSlots(
    slots,
    stickers,
    items,
    w,
    h,
    shortSide,
    keepClear,
  );
  if (slotted != null) return slotted;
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

/// Daftar stiker dari slot layout, atau null bila layout tidak punya slot.
///
/// Slot ke-i mengambil payload `items[i % items.length]` (shape/asset/warna
/// diputar); `x`/`y` fraksi kanvas (pusat, di-clamp 0..1), `size` fraksi
/// `shortSide` default `minSize` skin (nilai <= 0 jatuh ke `minSize`),
/// `rotation` derajat default 0. Tidak ada Random. Slot tetap lewat
/// `_keepClear` + `_clampToCanvas`. Entri bukan Map / x,y bukan num
/// dilewati; hasil kosong -> null.
List<PlacedSticker>? _placeFromSlots(
  List slots,
  Map stickers,
  List items,
  double w,
  double h,
  double shortSide,
  Rect? keepClear,
) {
  if (slots.isEmpty) return null;
  final minSize = ((stickers['minSize'] as num?)?.toDouble() ?? 0.08);
  final out = <PlacedSticker>[];
  for (var i = 0; i < slots.length; i++) {
    final e = slots[i];
    if (e is! Map) continue;
    final x = e['x'], y = e['y'];
    if (x is! num || y is! num) continue;
    if (items.isEmpty) continue;
    final item = items[i % items.length];
    if (item is! Map) continue;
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
        shape: item['shape'] as String?,
        asset: item['asset'] as String?,
        color: parseHex(item['color'] as String?, Colors.white),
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
