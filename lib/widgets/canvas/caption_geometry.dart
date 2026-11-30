import 'dart:math' as math;

import '../../core/catalogue/models.dart';

/// Caption for the date pill. Theme skins define their own caption in
/// `skin.raw['caption']` — (x, y) is the pill centre, y measured from
/// the top of the footer band in design space — and that is what the
/// original app renders: its pill sits at ~96.7% of the canvas height
/// on every layout, while the layout caption puts it at ~95.1%. The
/// layout caption stays the fallback (and the gate: no layout caption
/// = no pill at all), and its size caps the skin size so wide canvases
/// (grid/story) keep their measured pill size.
CaptionDef? resolveCaption(LayoutTemplate layout, SkinDef skin) {
  final layoutCaption = layout.caption;
  if (layoutCaption == null) return null;
  final cap = skin.raw['caption'];
  final bands = skin.raw['bands'];
  if (cap is! Map || bands is! Map) return layoutCaption;
  final designW = (bands['designWidth'] as num?)?.toDouble() ?? layout.canvasW;
  final designH = (bands['designHeight'] as num?)?.toDouble() ?? layout.canvasH;
  final footerB = (bands['footer'] as num?)?.toDouble() ?? 0;
  if (designW <= 0 || designH <= 0) return layoutCaption;
  final cx = (cap['x'] as num?)?.toDouble();
  final cy = (cap['y'] as num?)?.toDouble();
  final w = (cap['width'] as num?)?.toDouble();
  final h = (cap['height'] as num?)?.toDouble();
  if (cx == null || cy == null || w == null || h == null) {
    return layoutCaption;
  }
  final dxx = layout.canvasW / designW;
  final dyy = layout.canvasH / designH;
  final skinFont = (cap['fontSize'] as num?)?.toDouble();
  final skinSpacing = (cap['letterSpacing'] as num?)?.toDouble();
  // The layout's font/spacing are authored in the skin's design
  // units, so they scale by dyy to canvas units before the cap:
  // min(layout, skin * dxx) left Polaroid's font at 43px (layout 46,
  // skin 24 * 1.8) and its pill 79 design px too wide (311 vs 232 in
  // the original), while Story's stayed 30 px too narrow (317 vs
  // 347). With the dyy scale Polaroid resolves to 33px and Story to
  // 38px, both within a few px of the original.
  // The skin's font sets a floor for small layout fonts: grid_quad_card_4
  // authors 32, which after dyy (0.68) is 21.7 design and drew a pill 21%
  // narrower than the original's (179 vs 216 design). 0.74 * skin * dxx is
  // 32 design, which leaves polaroid_1 untouched (33 by dyy) and lands
  // grid_quad_card_4's pill at 42 against the original's 42. Larger layout
  // fonts (Story) keep their own value through the min().
  final resolvedFont = skinFont == null
      ? layoutCaption.fontSize * dyy
      : math.max(
          math.min(layoutCaption.fontSize * dyy, skinFont * dxx),
          skinFont * dxx * 0.74,
        );
  // The pill must be tall enough for its own font: the skin's pill
  // height (50 design px) was authored for the skin's 24px font, but
  // a layout with a big font does not fit in it, so the date text
  // rendered clipped. 1.5x lands polaroid_1 at 50 design units against
  // the original's 49.
  final resolvedH = math.max(h, resolvedFont * 1.5);
  // The pill centre sits at 96.7% of the canvas height in the
  // original app on every measured layout (Story 1857/1920,
  // Polaroid 1248/1290, Grid 1305/1350, Duo 1160/1200), while
  // (designH - footerB + cy) * dyy lands it at 97.6% — ~10-16
  // design px too low. Correct by 0.85% of the canvas height.
  // The pill is a small badge under the turkey, at the skin's *natural*
  // design size: measured 235x49 design units on polaroid_1's 1080-wide
  // canvas (the pill hugs its text, so the box only centres it). Scaling
  // the width by dxx (1.8) drew a 425-wide plate over the turkey's head.
  return CaptionDef(
    x: cx * dxx - w / 2,
    y: (designH - footerB + cy) * dyy - 0.0085 * layout.canvasH - resolvedH / 2,
    w: w,
    h: resolvedH,
    defaultText: layoutCaption.defaultText,
    fontSize: resolvedFont,
    uppercase: layoutCaption.uppercase,
    align: layoutCaption.align,
    useAccent: layoutCaption.useAccent,
    letterSpacing: skinSpacing == null
        ? layoutCaption.letterSpacing * dyy
        : math.min(layoutCaption.letterSpacing * dyy, skinSpacing * dxx),
  );
}
