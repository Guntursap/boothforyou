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

  factory SlotPlacement.raw(SlotRect slot) => SlotPlacement(
        x: slot.x,
        y: slot.y,
        w: slot.w,
        h: slot.h,
      );
}

/// Places a slot using the skin's bespoke rects, when the layout is in
/// the skin's `slotLayouts` allow-list.
class AuthoredSlotPlacement {
  final LayoutTemplate layout;
  final SkinDef skin;

  const AuthoredSlotPlacement(this.layout, this.skin);

  SlotPlacement? place(int index, SlotRect slot) {
    final only = skin.raw['slotLayouts'];
    final authored =
        only is! List || only.isEmpty || only.contains(layout.id);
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
    // Fit the whole slot group to ~80% of the body band instead
    // of scaling every slot by bodyH/canvasH: measured against
    // the original app, the old factor left Polaroid's single
    // slot 22% too short (636 vs 748 design px) and Grid Pair's
    // slots 17% too tall (437 vs 368). The group occupies most
    // of the body; the remaining ~20% is the footer turkey and
    // date pill below the slots. Never scale a group up past its
    // authored size.
    var groupTop = double.infinity;
    var groupBottom = double.negativeInfinity;
    for (final o in layout.slots) {
      if (o.y < groupTop) groupTop = o.y;
      if (o.y + o.h > groupBottom) groupBottom = o.y + o.h;
    }
    var k = bodyH / layout.canvasH;
    if (groupTop.isFinite && groupBottom > groupTop) {
      // 0.83 (was 0.82): Story's slot measures 1122 design px
      // tall post-inset in the original (borders 337-1459);
      // 0.80 leaves it 30 px short (1092) and 0.82 still 7 px
      // short (1115, bottom 1449 vs 1459). 0.83 lands it
      // ~1122 and pulls Polaroid's shortfall from ~60 px
      // toward ~50 px.
      k = 0.83 * bodyH / (groupBottom - groupTop);
      if (k > 1.0) k = 1.0;
    }
    final cx = s.x + s.w / 2;
    var sx = s.x;
    var sw = s.w;
    // The group's top sits at 0.16 * canvasH, not at
    // headerB + y * k: measured against the original app, the
    // first slot's pre-inset top is 0.157-0.162 of the canvas
    // height on every band-mapped layout (Polaroid 203/1290,
    // Grid Pair 207/1320, Story 311/1920) — the visible border
    // then lands just under the title. The old headerB + y * k
    // left Story 85 design px too high and Polaroid 48 too low.
    // Later slots keep their scaled offset from the first slot.
    var sy = 0.16 * layout.canvasH + (s.y - groupTop) * k;
    var sh = s.h * k;
    // Round slots stay round: square the compressed rect around its
    // mapped centre instead of leaving an ellipse or a pill.
    if (s.cornerRadius * 2 >= s.w - 0.5 &&
        s.cornerRadius * 2 >= s.h - 0.5) {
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

  late final AuthoredSlotPlacement _authored =
      AuthoredSlotPlacement(layout, skin);
  late final BandMappedSlotPlacement _bandMapped =
      BandMappedSlotPlacement(layout, skin);

  /// New-engine skins ship `bands`; they also carry a window/rim frame.
  bool get isNewEngine => skin.raw['bands'] is Map;

  Map? get slotChrome =>
      skin.raw['slot'] is Map ? skin.raw['slot'] as Map : null;

  SlotGeometry resolve(int index, SlotRect slot) {
    final placement = _authored.place(index, slot) ??
        _bandMapped.place(index, slot) ??
        SlotPlacement.raw(slot);
    var x = placement.x;
    var y = placement.y;
    var w = placement.w;
    var h = placement.h;

    // New-engine skins: the slot rect is inset by the frame stack M
    // (window + rim + outline widths, design px, plus a border allowance).
    // Measured against the original app: Happy Thanksgiving slots sit
    // ~23-28 design px inside the layout rect on Story/Classic (frame
    // stack = 12.6 window + 7.2 outline + 6 allowance = 25.8), while the
    // old thin-chrome inset (borderWidth + 2 = 3.2) left them flush to
    // the layout rect and visibly too wide. The frame stack applies
    // whenever the skin has bands, even when it also carries a `slot`
    // chrome block; the chrome inset is only for old skins without bands.
    final shortSide =
        math.min(layout.canvasW, layout.canvasH).toDouble();
    final chrome = slotChrome;
    if (isNewEngine) {
      final win0 = skin.raw['window'] as Map?;
      final winD = ((win0?['width'] as num?)?.toDouble() ?? 0) * shortSide;
      final rimD =
          ((win0?['rimWidth'] as num?)?.toDouble() ?? 0) * shortSide;
      final plate0 = skin.raw['plate'] as Map?;
      final outD =
          ((plate0?['outlineWidth'] as num?)?.toDouble() ?? 0) * shortSide;
      final m = winD + rimD + outD + 6.0;
      // Additive: x/y/w/h already carry the authored rect or the
      // band mapping; resetting them from the raw slot rect here would
      // undo that mapping.
      x += m;
      y += m;
      w -= m * 2;
      h -= m * 2;
    } else if (chrome != null) {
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
