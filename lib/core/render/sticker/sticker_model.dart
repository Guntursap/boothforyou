import 'dart:math' as math;
import 'dart:ui';

import '../../catalogue/models.dart';

/// Stiker hasil penempatan deterministik (posisi + rotasi + payload).
class PlacedSticker {
  final Rect rect;
  final double rotation;
  final String? shape;
  final String? asset;
  final Color color;

  const PlacedSticker({
    required this.rect,
    required this.rotation,
    required this.shape,
    required this.asset,
    required this.color,
  });
}

/// Skala design-space → canvas untuk skin yang punya `bands`. Tanpa
/// `bands` nilainya identitas `(1, 1, 0)`: posisi decor jatuh ke px
/// canvas apa adanya.
class BandScale {
  final double dxx;
  final double dyy;
  final double designH;

  /// Skala artwork decor. Bukan `dxx` dan bukan `dyy`: app asli menarik
  /// artwork pada `min(dxx, 1.5 * dyy)` (diukur dari capture ref di
  /// `ref_layout_themes` untuk 12 layout, 3 skin: header ribbon, pumpkin,
  /// checker band). Konsekuensinya kanvas lebar (landscape 1800x600)
  /// mengecilkan artwork ke 0,5 dan `strip_double_8` (1200x1800)
  /// membesarkannya ke 1,5, sedangkan strip 600-wide tetap 1. Angka ini
  /// juga dipakai caption: di landscape pill menyusut sebanding.
  final double artwork;

  const BandScale(this.dxx, this.dyy, this.designH, {double? artwork})
      : artwork = artwork ?? 1.0;

  factory BandScale.fromSkin(SkinDef skin, LayoutTemplate layout) {
    final bands = skin.raw['bands'] as Map?;
    if (bands == null) return const BandScale(1.0, 1.0, 0.0);
    final dw = (bands['designWidth'] as num?)?.toDouble() ?? layout.canvasW;
    final designH =
        (bands['designHeight'] as num?)?.toDouble() ?? layout.canvasH;
    var dxx = 1.0, dyy = 1.0;
    if (dw > 0) dxx = layout.canvasW / dw;
    if (designH > 0) dyy = layout.canvasH / designH;
    return BandScale(dxx, dyy, designH,
        artwork: math.min(dxx, 1.5 * dyy));
  }
}
