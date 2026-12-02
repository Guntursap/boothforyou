import '../../core/catalogue/models.dart';

/// One slot placed on the canvas, in design units.
class SlotGeometry {
  final double x, y, w, h;
  final double cornerRadius;
  final double rotation;

  const SlotGeometry({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.cornerRadius,
    required this.rotation,
  });

  SlotRect toSlotRect() => SlotRect(x, y, w, h, cornerRadius, rotation);
}

/// Picks the slot rects one skin draws.
///
/// The catalogue ships two authored sets per layout: `slots` (the plain
/// skin, the patokan every skin without a window band draws unchanged) and
/// `themeSlots` (what the themed skins draw, where the group is laid out
/// into the skin's header/footer body). Measured on the original app the
/// two are not related by one transform — x/width are inset by the band
/// while y/height are re-laid out — so neither is derived from the other.
class SlotGeometryResolver {
  final LayoutTemplate layout;
  final SkinDef skin;

  SlotGeometryResolver({required this.layout, required this.skin});

  /// Themed skins ship `bands`; plain and the legacy skins do not. That is
  /// the only skin property that decides geometry.
  bool get isThemed => skin.raw['bands'] is Map;

  List<SlotRect> get _source {
    final themed = layout.themeSlots;
    if (isThemed && themed != null && themed.length == layout.slots.length) {
      return themed;
    }
    return layout.slots;
  }

  SlotGeometry resolve(int index, SlotRect fallback) {
    final rect = index < _source.length ? _source[index] : fallback;
    return SlotGeometry(
      x: rect.x,
      y: rect.y,
      w: rect.w,
      h: rect.h,
      cornerRadius: rect.cornerRadius,
      // Plain data stores the rect itself (the tilt layouts' AABB was
      // converted once when the data was measured); rotating it here
      // reproduces the original's tilted cards.
      rotation: rect.rotation,
    );
  }
}
