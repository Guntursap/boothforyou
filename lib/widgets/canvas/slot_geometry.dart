import 'dart:math' as math;

import '../../core/catalogue/models.dart';

/// One slot placed on the canvas, in design units.
///
/// [overridesChrome] is true when the skin authored this slot's rect
/// explicitly (`skin.raw['slots']`), which lets the slot chrome block
/// override the corner radius.
class SlotGeometry {
  final double x, y, w, h;
  final double cornerRadius;
  final double rotation;
  final bool overridesChrome;

  const SlotGeometry({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.cornerRadius,
    required this.rotation,
    required this.overridesChrome,
  });

  SlotRect toSlotRect() => SlotRect(x, y, w, h, cornerRadius, rotation);
}

/// Placement result before the frame-stack inset is applied.
class SlotPlacement {
  final double x, y, w, h;
  final bool overridesChrome;

  const SlotPlacement({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    this.overridesChrome = false,
  });

  factory SlotPlacement.raw(SlotRect slot) =>
      SlotPlacement(x: slot.x, y: slot.y, w: slot.w, h: slot.h);
}

/// Places a slot using the skin's bespoke rects, when the layout is in
/// the skin's `slotLayouts` allow-list.
class AuthoredSlotPlacement {
  final LayoutTemplate layout;
  final SkinDef skin;

  const AuthoredSlotPlacement(this.layout, this.skin);

  SlotPlacement? place(int index, SlotRect slot) {
    final only = skin.raw['slotLayouts'];
    final authored = only is! List || only.isEmpty || only.contains(layout.id);
    final rawSlots = skin.raw['slots'];
    if (!authored ||
        rawSlots is! List ||
        index >= rawSlots.length ||
        rawSlots[index] is! Map) {
      return null;
    }
    final o = rawSlots[index] as Map;
    return SlotPlacement(
      x: (o['x'] as num?)?.toDouble() ?? slot.x,
      y: (o['y'] as num?)?.toDouble() ?? slot.y,
      w: (o['width'] as num?)?.toDouble() ?? slot.w,
      h: (o['height'] as num?)?.toDouble() ?? slot.h,
      overridesChrome: true,
    );
  }
}

/// Maps the layout's own slot group into the skin's body band.
class BandMappedSlotPlacement {
  final LayoutTemplate layout;
  final SkinDef skin;

  const BandMappedSlotPlacement(this.layout, this.skin);

  SlotPlacement? place(int index, SlotRect s) {
    final bands = skin.raw['bands'] as Map?;
    if (bands == null) return null;
    final designH =
        (bands['designHeight'] as num?)?.toDouble() ?? layout.canvasH;
    final dyy = designH > 0 ? layout.canvasH / designH : 1.0;
    // Slot rects stay in the layout's own units (widths/arrangement
    // untouched), and only the vertical band is compressed: header art
    // is drawn at natural size, so reserve its design height and let
    // the footer shrink with the canvas. Scaled per-axis by the skin's
    // design width instead, grids/collages/landscape strips would blow
    // up (1350/600 = 2.25x wide) and merge their slots.
    final headerB = ((bands['header'] as num?)?.toDouble() ?? 0);
    final footerB = ((bands['footer'] as num?)?.toDouble() ?? 0) * dyy;
    final bodyH = layout.canvasH - headerB - footerB;
    if (bodyH <= 0) return null;
    // Fit the group into the body band at 0.845 and anchor the first
    // slot at 0.176 * canvasH, capped at 2 x canvasW. Both are measured
    // on the original app's Thanksgiving captures, in design units with
    // square pixels (kx 2.483 / ky 2.481 on polaroid_1):
    //   polaroid_1        slot box y 226..985 (761 tall) for a 912 group
    //   grid_quad_card_4  216..563 and 583..930
    //   grid_pair_2       238..623 and 643..1030
    //   sgle_frame_1      238..1030
    // The anchor is not global: every 600x1800 strip puts its first slot
    // at y 212 (0.118 of the canvas) instead of 317, while 600x1200
    // strips use 202..210, 1200x1800 uses 315 and 1800x600 uses 107.
    // All of those are 0.176 * min(canvasH, 2 * canvasW); only canvases
    // taller than 2:1 (the 600x1800 strips) shrink the anchor. The old
    // 0.83 and 0.16 left Polaroid's slot 10 and quad_card's 6 too short;
    // scaling every slot by bodyH/canvasH instead would ignore the
    // skin's header/footer bands entirely.
    var groupTop = double.infinity;
    var groupBottom = double.negativeInfinity;
    for (final o in layout.slots) {
      if (o.y < groupTop) groupTop = o.y;
      if (o.y + o.h > groupBottom) groupBottom = o.y + o.h;
    }
    // 0.845 is the polaroid/grid fit measured first; layouts whose group
    // fills a different share of the band carry their own measured
    // `bandFit` (strips 0.96, story 0.79, square canvases 0.88).
    final fit = layout.bandFit ?? 0.845;
    var k = bodyH / layout.canvasH;
    if (groupTop.isFinite && groupBottom > groupTop) {
      k = fit * bodyH / (groupBottom - groupTop);
      if (k > 1.0) k = 1.0;
    }
    final cx = s.x + s.w / 2;
    var sx = s.x;
    var sw = s.w;
    // Later slots keep their scaled offset from the first slot, so the
    // group's internal spacing follows the same k as its height.
    final anchor =
        layout.anchorY ?? 0.176 * math.min(layout.canvasH, layout.canvasW * 2);
    var sy = anchor + (s.y - groupTop) * k;
    var sh = s.h * k;
    // Round slots stay round: square the compressed rect around its
    // mapped centre instead of leaving an ellipse or a pill.
    if (s.cornerRadius * 2 >= s.w - 0.5 && s.cornerRadius * 2 >= s.h - 0.5) {
      final d = math.min(sw, sh);
      sx = cx - d / 2;
      sy = sy + sh / 2 - d / 2;
      sw = d;
      sh = d;
    }
    return SlotPlacement(x: sx, y: sy, w: sw, h: sh);
  }
}

/// Resolves the final on-canvas rect for every slot of a dressed layout:
/// placement (authored / band-mapped / raw) plus the skin's frame-stack
/// inset.
class SlotGeometryResolver {
  final LayoutTemplate layout;
  final SkinDef skin;

  SlotGeometryResolver({required this.layout, required this.skin});

  late final AuthoredSlotPlacement _authored = AuthoredSlotPlacement(
    layout,
    skin,
  );
  late final BandMappedSlotPlacement _bandMapped = BandMappedSlotPlacement(
    layout,
    skin,
  );

  /// New-engine skins ship `bands`; they also carry a window/rim frame.
  bool get isNewEngine => skin.raw['bands'] is Map;

  Map? get slotChrome =>
      skin.raw['slot'] is Map ? skin.raw['slot'] as Map : null;

  SlotGeometry resolve(int index, SlotRect slot) {
    final placement =
        _authored.place(index, slot) ??
        _bandMapped.place(index, slot) ??
        SlotPlacement.raw(slot);
    var x = placement.x;
    var y = placement.y;
    var w = placement.w;
    var h = placement.h;

    // New-engine skins paint the window frame *inside* the slot rect, so
    // the rect is not inset at all: measured on the original app, the
    // cream frame's outer edge is exactly the band-mapped rect (polaroid_1
    // x 84 = the authored slot edge, y 226 = the 0.176 anchor). The old
    // frame-stack inset (window + rim + outline + 6 allowance = 25.8 per
    // side) shortened every slot by 51.6 design units. Old skins without
    // bands keep their thin chrome inset below.
    final chrome = slotChrome;
    if (!isNewEngine && chrome != null) {
      final bw = ((chrome['borderWidth'] as num?)?.toDouble() ?? 1.2);
      final m = bw + 2.0;
      x += m;
      y += m;
      w -= m * 2;
      h -= m * 2;
    }

    return SlotGeometry(
      x: x,
      y: y,
      w: w,
      h: h,
      cornerRadius: slot.cornerRadius,
      rotation: slot.rotation,
      overridesChrome: placement.overridesChrome,
    );
  }
}
