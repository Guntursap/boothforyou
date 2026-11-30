import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/catalogue/models.dart';
import '../../core/filter/lut_filter.dart';
import '../../core/image/photo_source.dart';
import '../../core/render/photo_adjust.dart';
import '../../core/render/skin_painter.dart';
import '../../core/render/sticker_layer.dart';
import 'template_layers.dart';

/// Full editor canvas, mirroring `template_canvas.dart`: skin dressing,
/// gesture-editable photos (pan/zoom committed per slot), divider layers,
/// stickers, caption. Export captures this subtree via RepaintBoundary.
class TemplateCanvas extends StatefulWidget {
  final LayoutTemplate layout;
  final SkinDef skin;
  final List<FilterDef> filters;
  final List<PhotoAdjust> adjusts;
  final List<bool> mirrored;
  final List<PhotoSource?> photos;
  final String captionText;
  final int? selectedSlot;
  final void Function(int slot)? onSlotTap;
  final double displayWidth;

  /// When true (export capture): no selection ring, no empty-slot plus
  /// or fill — empty slots show the skin background, like the original.
  final bool hideChrome;

  /// "Latar" background override (Bingkai panel). Null = skin background.
  final Color? backgroundOverride;

  /// "Warna tanggal" caption override. Null = caption default.
  final Color? captionColor;

  /// Remote catalogue base for `asset` layers in remote form.
  final String catalogBase;
  const TemplateCanvas({
    super.key,
    required this.layout,
    required this.skin,
    required this.filters,
    this.adjusts = const [],
    this.mirrored = const [],
    required this.photos,
    required this.captionText,
    this.selectedSlot,
    this.onSlotTap,
    this.displayWidth = 300,
    this.hideChrome = false,
    this.backgroundOverride,
    this.captionColor,
    this.catalogBase = '',
  });
  @override
  State<TemplateCanvas> createState() => _TemplateCanvasState();
}

class _LiveGesture {
  SlotCrop base;
  Offset acc;
  double factor;
  _LiveGesture(this.base) : acc = Offset.zero, factor = 1;
}

class _TemplateCanvasState extends State<TemplateCanvas> {
  final Map<int, SlotCrop> _crops = {};
  final Map<int, _LiveGesture> _live = {};

  SlotCrop _cropOf(int i) => _crops[i] ?? const SlotCrop();

  void _onScaleStart(int i) {
    _live[i] = _LiveGesture(_cropOf(i));
  }

  void _onScaleUpdate(int i, ScaleUpdateDetails d, double slotW, double slotH) {
    final live = _live[i];
    if (live == null) return;
    setState(() {
      live.factor = d.scale.clamp(0.5, 4.0);
      live.acc += d.focalPointDelta;
    });
  }

  void _onScaleEnd(int i, double slotW, double slotH) {
    final live = _live.remove(i);
    if (live == null) return;
    setState(() {
      _crops[i] = SlotCrop(
        scale: (live.base.scale * live.factor).clamp(1.0, 4.0),
        dx: live.base.dx + live.acc.dx / slotW,
        dy: live.base.dy + live.acc.dy / slotH,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final layout = widget.layout;
    final scale = widget.displayWidth / layout.canvasW;
    final w = widget.displayWidth;
    final h = layout.canvasH * scale;
    final captionDef = _resolvedCaption();
    return SizedBox(
      width: w,
      height: h,
      child: Stack(
        children: [
          // Purely visual layers must not steal slot taps: a
          // CustomPaint with a painter hit-tests its whole bounds.
          Positioned.fill(
            child: IgnorePointer(
              child: SkinBackground(
                layout: layout,
                skin: widget.skin,
                scale: scale,
                backgroundOverride: widget.backgroundOverride,
              ),
            ),
          ),
          for (var i = 0; i < layout.slots.length; i++)
            _slot(layout.slots[i], i, scale),
          Positioned.fill(
            child: IgnorePointer(
              child: TemplateLayers(
                layout: layout,
                sx: scale,
                sy: scale,
                catalogBase: widget.catalogBase,
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: StickerLayer(
                layout: layout,
                skin: widget.skin,
                scale: scale,
              ),
            ),
          ),
          if (captionDef != null) _caption(captionDef, scale),
        ],
      ),
    );
  }

  Widget _slot(SlotRect s, int i, double scale) {
    // Slot geometry: the authored layout (see `slotLayouts`) uses the
    // skin's bespoke rects verbatim. Any other layout keeps its own
    // arrangement, mapped into the skin's body region (below the header
    // art, above the footer art) so dressing never collides with photos.
    // Sizes stay aspect-true per axis; photos cover-crop, so the mapping
    // is invisible — this mirrors the original app on every layout.
    final rawSlots = widget.skin.raw['slots'];
    Map? slotChrome;
    final slotRaw = widget.skin.raw['slot'];
    if (slotRaw is Map) slotChrome = slotRaw;
    final only = widget.skin.raw['slotLayouts'];
    final authored = only is! List ||
        only.isEmpty ||
        only.contains(widget.layout.id);
    var useOverride = false;
    var sx = s.x;
    var sy = s.y;
    var sw = s.w;
    var sh = s.h;
    if (authored &&
        rawSlots is List &&
        i < rawSlots.length &&
        rawSlots[i] is Map) {
      final o = rawSlots[i] as Map;
      sx = (o['x'] as num?)?.toDouble() ?? sx;
      sy = (o['y'] as num?)?.toDouble() ?? sy;
      sw = (o['width'] as num?)?.toDouble() ?? sw;
      sh = (o['height'] as num?)?.toDouble() ?? sh;
      useOverride = true;
    } else {
      final bands = widget.skin.raw['bands'] as Map?;
      if (bands != null) {
        final designH =
            (bands['designHeight'] as num?)?.toDouble() ?? widget.layout.canvasH;
        final dyy = designH > 0 ? widget.layout.canvasH / designH : 1.0;
        // Slot rects stay in the layout's own units (widths/arrangement
        // untouched), and only the vertical band is compressed: header art
        // is drawn at natural size, so reserve its design height and let
        // the footer shrink with the canvas. Scaled per-axis by the skin's
        // design width instead, grids/collages/landscape strips would blow
        // up (1350/600 = 2.25x wide) and merge their slots.
        final headerB = ((bands['header'] as num?)?.toDouble() ?? 0);
        final footerB =
            ((bands['footer'] as num?)?.toDouble() ?? 0) * dyy;
        final bodyH = widget.layout.canvasH - headerB - footerB;
        if (bodyH > 0) {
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
          for (final o in widget.layout.slots) {
            if (o.y < groupTop) groupTop = o.y;
            if (o.y + o.h > groupBottom) groupBottom = o.y + o.h;
          }
          var k = bodyH / widget.layout.canvasH;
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
          sx = s.x;
          sw = s.w;
          // The group's top sits at 0.16 * canvasH, not at
          // headerB + y * k: measured against the original app, the
          // first slot's pre-inset top is 0.157-0.162 of the canvas
          // height on every band-mapped layout (Polaroid 203/1290,
          // Grid Pair 207/1320, Story 311/1920) — the visible border
          // then lands just under the title. The old headerB + y * k
          // left Story 85 design px too high and Polaroid 48 too low.
          // Later slots keep their scaled offset from the first slot.
          sy = 0.16 * widget.layout.canvasH + (s.y - groupTop) * k;
          sh = s.h * k;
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
        }
      }
    }
    // New-engine skins: the slot rect is inset by the frame stack M
    // (window + rim + outline widths, design px, plus a border allowance).
    // Measured against the original app: Happy Thanksgiving slots sit
    // ~23-28 design px inside the layout rect on Story/Classic (frame
    // stack = 12.6 window + 7.2 outline + 6 allowance = 25.8), while the
    // old thin-chrome inset (borderWidth + 2 = 3.2) left them flush to
    // the layout rect and visibly too wide. The frame stack applies
    // whenever the skin has bands, even when it also carries a `slot`
    // chrome block; the chrome inset is only for old skins without bands.
    final newEngine = widget.skin.raw['bands'] is Map;
    final shortSide = math
        .min(widget.layout.canvasW, widget.layout.canvasH)
        .toDouble();
    if (newEngine) {
      final win0 = widget.skin.raw['window'] as Map?;
      final winD = ((win0?['width'] as num?)?.toDouble() ?? 0) * shortSide;
      final rimD = ((win0?['rimWidth'] as num?)?.toDouble() ?? 0) * shortSide;
      final plate0 = widget.skin.raw['plate'] as Map?;
      final outD =
          ((plate0?['outlineWidth'] as num?)?.toDouble() ?? 0) * shortSide;
      final m = winD + rimD + outD + 6.0;
      // Additive: sx/sy/sw/sh already carry the authored rect or the
      // band mapping; resetting them from the raw slot rect here would
      // undo that mapping.
      sx += m;
      sy += m;
      sw -= m * 2;
      sh -= m * 2;
    } else if (slotChrome != null) {
      final bw =
          ((slotChrome['borderWidth'] as num?)?.toDouble() ?? 1.2);
      final m = bw + 2.0;
      sx += m;
      sy += m;
      sw -= m * 2;
      sh -= m * 2;
    }
    const cream = Color(0xFFF5E8D5);
    final r = SlotRect(sx, sy, sw, sh, s.cornerRadius, s.rotation);
    final swPx = sw * scale;
    final shPx = sh * scale;
    final f = i < widget.photos.length ? widget.photos[i] : null;
    final live = _live[i];
    Widget content;
    final radius = useOverride && slotChrome != null
        ? BorderRadius.circular(
            ((slotChrome['cornerRadius'] as num?)?.toDouble() ?? 10.0) *
                scale)
        : BorderRadius.all(r.displayRadius(scale));
    final border = (swPx * 0.012).clamp(2.0, 5.0);
    final selected = widget.selectedSlot == i;
    // Empty slot: light backgrounds get a grey fill with a grey plus and
    // no border; old skins keep this look.
    final bg = widget.backgroundOverride ?? widget.skin.background;
    final light = bg.computeLuminance() > 0.6;
    // New-engine frame: window color/translucency, width from window+rim.
    Color frameColor = cream;
    double frameWidth = border;
    Color fillColor = light ? const Color(0xFFEAEAEA) : const Color(0x00000000);
    Color plusColor = light ? const Color(0xFFBDBDBD) : cream;
    if (newEngine) {
      final win = widget.skin.raw['window'] as Map?;
      final winColors = win?['colors'] as List?;
      frameColor = parseHex(
        (winColors != null && winColors.isNotEmpty
                ? winColors.first as String?
                : null) ??
            win?['color'] as String?,
        cream,
      );
      // The window fraction is of the skin's design width (600), not
      // the canvas short side: 0.01167 * 600 = 7 design px, and the
      // original app's slot border measures ~7 design px thick (Story
      // top border 337-344). Using shortSide (1080) gives 12.6px,
      // and the slot-chrome override below used to clobber this with
      // the 1.2px borderWidth, leaving a hairline frame.
      final bands = widget.skin.raw['bands'] as Map?;
      final designW =
          (bands?['designWidth'] as num?)?.toDouble() ?? shortSide;
      final winW = ((win?['width'] as num?)?.toDouble() ?? 0) * designW;
      final rimW = ((win?['rimWidth'] as num?)?.toDouble() ?? 0) * designW;
      frameWidth = math.max(2.0, (winW + rimW) * scale);
      // The slot frame is opaque cream in the original app (its border
      // measures r>215 on the Thanksgiving skin); the old 0.65 alpha
      // left it dark and mottled against the maroon fill, and it fell
      // below the cream threshold in pixel checks.
      frameColor = frameColor.withValues(alpha: 1.0);
      fillColor = const Color(0x00000000);
      plusColor = const Color(0xFFFFFFFF);
    }
    double? plusSizePx;
    if (slotChrome != null) {
      // Skin chrome: opaque fill (pattern must not show through), full
      // alpha border, scaled thin width and plus. For new-engine skins
      // the frame width stays the window width (~7 design px, measured
      // on the original app) — the chrome's 1.2px borderWidth would
      // clobber it into a hairline. The chrome override only applies
      // to old skins without bands.
      fillColor = parseHex(slotChrome['fill'] as String?, fillColor);
      frameColor =
          parseHex(slotChrome['borderColor'] as String?, frameColor);
      if (!newEngine) {
        frameWidth = math.max(
            1.0,
            ((slotChrome['borderWidth'] as num?)?.toDouble() ?? 1.2) *
                scale);
      }
      final plusOpacity =
          ((slotChrome['plusOpacity'] as num?)?.toDouble() ?? 0.45)
              .clamp(0.0, 1.0);
      plusColor =
          const Color(0xFFFFFFFF).withValues(alpha: plusOpacity);
      // `plusSize` is the '+' font size as a percentage of the slot's
      // smaller side, not design px: treating it as design px
      // (28 * scale ≈ 14px on a phone) renders a barely visible
      // speck. The glyph's ink box is ~79% of the font size, so the
      // painted cross arm is plusSize * 0.79 ≈ 22% of the slot's
      // smaller side (measured 0.19-0.23 across strip/grid/story
      // layouts in the original app).
      plusSizePx = (((slotChrome['plusSize'] as num?)?.toDouble() ??
                  28.0) /
              100) *
          0.79 *
          math.min(swPx, shPx);
    }
    if (f == null) {
      content = widget.hideChrome
          ? const SizedBox.expand()
          : Container(
              decoration: BoxDecoration(
                color: fillColor,
                borderRadius: radius,
                border: (light && !selected && !newEngine)
                    ? null
                    : Border.all(
                        color: selected ? const Color(0xFFF0A35E) : frameColor,
                        width: selected ? frameWidth + 1 : frameWidth,
                      ),
              ),
              child: Center(
                // Skin-chrome slots get a painted cross whose arm length
                // is `plusSize` (percent of the slot, see above); other
                // skins keep the plain text plus.
                child: plusSizePx != null
                    ? _PlusMark(size: plusSizePx, color: plusColor)
                    : Text(
                        '+',
                        style: TextStyle(
                            color: plusColor, fontSize: 28),
                      ),
              ),
            );
    } else {
      final slotFilter = i < widget.filters.length
          ? widget.filters[i]
          : widget.filters.first;
      final slotAdjust = i < widget.adjusts.length
          ? widget.adjusts[i]
          : const PhotoAdjust();
      content = FilteredPhoto(
        photo: f,
        filter: slotFilter,
        adjust: slotAdjust,
        crop: _cropOf(i),
        width: swPx,
        height: shPx,
      );
      if (i < widget.mirrored.length && widget.mirrored[i]) {
        content = Transform(
          transform: Matrix4.identity()..scaleByDouble(-1.0, 1.0, 1.0, 1.0),
          alignment: Alignment.center,
          child: content,
        );
      }
      if (live != null) {
        content = Transform(
          transform: Matrix4.identity()
            ..translateByDouble(live.acc.dx, live.acc.dy, 0, 1)
            ..scaleByDouble(live.factor, live.factor, 1, 1),
          alignment: Alignment.center,
          child: content,
        );
      }
    }
    // gestures stay axis-aligned on the unrotated box.
    final visual = Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        border: (f != null || selected) && !widget.hideChrome
            ? Border.all(
                color: selected
                    ? const Color(0xFFF0A35E)
                    : const Color(0xFFF5E8D5),
                width: selected ? border + 1 : border,
              )
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: content,
    );
    return Positioned(
      left: r.x * scale,
      top: r.y * scale,
      width: swPx,
      height: shPx,
      child: GestureDetector(
        // Opaque: filled photos paint without hit-testing, so the
        // detector must claim its own rect (empty slots hit via '+').
        behavior: HitTestBehavior.opaque,
        onTap: widget.onSlotTap == null ? null : () => widget.onSlotTap!(i),
        onScaleStart: f == null ? null : (_) => _onScaleStart(i),
        onScaleUpdate: f == null
            ? null
            : (d) => _onScaleUpdate(i, d, swPx, shPx),
        onScaleEnd: f == null ? null : (_) => _onScaleEnd(i, swPx, shPx),
        child: r.rotation == 0
            ? visual
            : Transform.rotate(
                angle: r.rotation * math.pi / 180,
                alignment: Alignment.center,
                child: visual,
              ),
      ),
    );
  }

  /// Caption for the date pill. Theme skins define their own caption in
  /// `skin.raw['caption']` — (x, y) is the pill centre, y measured from
  /// the top of the footer band in design space — and that is what the
  /// original app renders: its pill sits at ~96.7% of the canvas height
  /// on every layout, while the layout caption puts it at ~95.1%. The
  /// layout caption stays the fallback (and the gate: no layout caption
  /// = no pill at all), and its size caps the skin size so wide canvases
  /// (grid/story) keep their measured pill size.
  CaptionDef? _resolvedCaption() {
    final layoutCaption = widget.layout.caption;
    if (layoutCaption == null) return null;
    final cap = widget.skin.raw['caption'];
    final bands = widget.skin.raw['bands'];
    if (cap is! Map || bands is! Map) return layoutCaption;
    final designW = (bands['designWidth'] as num?)?.toDouble() ??
        widget.layout.canvasW;
    final designH = (bands['designHeight'] as num?)?.toDouble() ??
        widget.layout.canvasH;
    final footerB = (bands['footer'] as num?)?.toDouble() ?? 0;
    if (designW <= 0 || designH <= 0) return layoutCaption;
    final cx = (cap['x'] as num?)?.toDouble();
    final cy = (cap['y'] as num?)?.toDouble();
    final w = (cap['width'] as num?)?.toDouble();
    final h = (cap['height'] as num?)?.toDouble();
    if (cx == null || cy == null || w == null || h == null) {
      return layoutCaption;
    }
    final dxx = widget.layout.canvasW / designW;
    final dyy = widget.layout.canvasH / designH;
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
          0.0085 * widget.layout.canvasH -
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

  /// Caption pill background: the skin plate color when the new engine
  /// defines one (matches Play's cream pill), else white.
  Color? _captionPlate() {
    final plate = widget.skin.raw['plate'] as Map?;
    if (plate == null) return null;
    return parseHex(plate['color'] as String?);
  }

  Widget _caption(CaptionDef c, double scale) {
    final text = widget.captionText;
    if (text.isEmpty) return const SizedBox.shrink();
    final align = switch (c.align) {
      'left' => TextAlign.left,
      'right' => TextAlign.right,
      _ => TextAlign.center,
    };
    return Positioned(
      left: c.x * scale,
      top: c.y * scale,
      width: c.w * scale,
      height: c.h * scale,
      child: Center(
        child: Container(
          padding: EdgeInsets.symmetric(
            // The original app's date pill hugs the text: ~5-12px of
            // cream on each side in total on a phone (pill 97-105px
            // wide for ~85-100px of text), not the ~27px the 0.9
            // factor produced (pill 123-127px wide).
            horizontal: (c.fontSize * scale * 0.3).clamp(6.0, 28.0),
            // Vertical 0.45 (was 0.35): Story's pill rendered 59
            // design px tall for a 38px font, 9px short of the
            // original's 68 — the date text sat tight against the
            // pill's top and bottom edge. 0.45 lands it ~66px.
            vertical: (c.fontSize * scale * 0.45).clamp(2.0, 10.0),
          ),
          decoration: BoxDecoration(
            color: _captionPlate() ?? Colors.white,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            text,
            textAlign: align,
            style: TextStyle(
              fontSize: (c.fontSize * scale).clamp(6.0, 40.0),
              letterSpacing: c.letterSpacing * scale,
              color:
                  widget.captionColor ??
                  (c.useAccent ? widget.skin.accent : Colors.black87),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// Painted "+" for an empty slot, arm length `size`, bar thickness 20%
/// of the arm. A text glyph can't be sized reliably here (its ink box is
/// ~half the font size, so the plus came out tiny); a painted cross
/// matches the original app's plus exactly at any slot size.
class _PlusMark extends StatelessWidget {
  final double size;
  final Color color;
  const _PlusMark({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _PlusPainter(color)),
    );
  }
}

class _PlusPainter extends CustomPainter {
  final Color color;
  _PlusPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    // Bar thickness ~0.12 x the arm: the original draws a text '+',
    // whose strokes are thin (measured ~4-5px on a 39px plus);
    // 0.2 x looked like a fat marker cross next to it.
    final t = size.shortestSide * 0.12;
    final paint = Paint()..color = color;
    final c = size.center(Offset.zero);
    canvas.drawRect(
        Rect.fromCenter(center: c, width: size.width, height: t), paint);
    canvas.drawRect(
        Rect.fromCenter(center: c, width: t, height: size.height), paint);
  }

  @override
  bool shouldRepaint(covariant _PlusPainter old) => old.color != color;
}
