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
  final designW =
      (bands['designWidth'] as num?)?.toDouble() ?? layout.canvasW;
  final designH =
      (bands['designHeight'] as num?)?.toDouble() ?? layout.canvasH;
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
  final resolvedFont = skinFont == null
      ? layoutCaption.fontSize * dyy
      : math.min(layoutCaption.fontSize * dyy, skinFont * dxx);
  // The pill must be tall enough for its own font: the skin's pill
  // height (50 design px) was authored for the skin's 24px font, but
  // a layout with a big font does not fit in it, so the date text
  // rendered clipped (Story's "30 NOV 2026" had its tops and
  // bottoms cut by the pill's edge). Grow the pill to the font:
  // 1.8x (was 1.5x) lands Story at ~69 design px vs 68 in the
  // original. (Polaroid's pill grows to ~59 vs 45 in the original;
  // that layout gets its own pass later.)
  final resolvedH = math.max(h * dyy, resolvedFont * 1.8);
  // The pill centre sits at 96.7% of the canvas height in the
  // original app on every measured layout (Story 1857/1920,
  // Polaroid 1248/1290, Grid 1305/1350, Duo 1160/1200), while
  // (designH - footerB + cy) * dyy lands it at 97.6% — ~10-16
  // design px too low. Correct by 0.85% of the canvas height.
  return CaptionDef(
    x: cx * dxx - (w * dxx) / 2,
    y: (designH - footerB + cy) * dyy -
        0.0085 * layout.canvasH -
        resolvedH / 2,
    w: w * dxx,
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
