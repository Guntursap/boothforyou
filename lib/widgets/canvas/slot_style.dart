import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/catalogue/models.dart';
import 'slot_geometry.dart';

/// Frame cream used by themed slots and the default empty-slot border.
const slotFrameCream = Color(0xFFF5E8D5);

/// Selection ring color.
const slotSelectionOrange = Color(0xFFF0A35E);

/// Painted plus arm of a themed slot, as a fraction of the slot's short
/// side. Measured on `ref_thanksgiving/polaroid_1.png`: the cross spans
/// 78 px of a 480-wide capture whose canvas is 434 px for 1080 design,
/// i.e. 193 design on the slot's 758-unit short side (0.255).
const kPlusSlotFactor = 0.245;

/// Painted plain plus length, as a fraction of the slot's short side.
/// Measured across the plain captures: 237 design on polaroid_1's 912-unit
/// slot, 137 on strip_classic_3's 531, 250 on single_frame_1's 960 and
/// 162 on grid_pair_2's 624 — 0.258-0.261 everywhere (0.26).
const kPlainPlusFactor = 0.26;

/// Plain plus bar thickness, as a fraction of its length: measured 21
/// design on the 237 length, 12.8/137, 22/250 and 14.4/162 (0.088-0.093).
const kPlainPlusBar = 0.09;

/// The original draws the plain plus as two rounded 189-grey bars, and the
/// 2x2 stroke overlap at the centre reads #939393 (measured 18 px core on
/// polaroid_1's 21-design bar).
const kPlainPlusCore = Color(0xFF939393);

/// Corner radius of a slot the layout left unauthored, as a fraction of
/// the slot's short side. Measured on the original app by the straight
/// span of each cream edge: polaroid_1's arcs start 48-55 design units in
/// from a 912x761 box (the 0.09 default drew 82), Story's ~62 on a
/// 908-unit slot.
const kSlotRadiusFactor = 0.066;

/// Plain-skin radius for a slot the layout left unauthored. The plain
/// reference captures show square corners on every non-round layout
/// (measured radius median 0.3 design), while the themed skins keep the
/// authored/measured [kSlotRadiusFactor]. Layouts that ship an authored
/// `cornerRadius` (rounds, circles, capsules) keep it on both skins.
const kPlainRadiusFactor = 0.0;

/// Empty-slot fill and plus of the plain skin, measured on the original
/// app: slots are #F2F2F2 on the layout's own background with a #BDBDBD
/// cross and no frame at all.
const kPlainSlotFill = Color(0xFFF2F2F2);
const kPlainPlusColor = Color(0xFFBDBDBD);

/// Themed plus bar thickness, as a fraction of its arm. Measured 6 px on a
/// 78 px arm in `ref_thanksgiving/polaroid_1.png`.
const kThemedPlusBar = 0.078;

/// Bar thickness of a legacy skin's cross, as a fraction of its arm.
/// `ref_skins/halloween` measures a 16.3 design bar on a 138.8 arm.
const kLegacyPlusBar = 0.117;

/// Empty-slot fill and cross of a legacy skin, as alpha blends over the
/// skin background. Measured on the 12 ref captures: light backgrounds get
/// black 5% (`#FDEEF2` -> `#F0E2E6`) and dark ones white 6%
/// (`#14100F` -> `#242120`); the cross follows the same rule at black 26%
/// (`#FDEEF2` -> `#BBB2B4`) and white 35% (`#14100F` -> `#666463`).
const kLegacyFillShade = Color(0x0D000000);
const kLegacyFillTint = Color(0x10FFFFFF);
const kLegacyPlusShade = Color(0x42000000);
const kLegacyPlusTint = Color(0x59FFFFFF);

/// How one slot should be framed and filled.
///
/// Pure value object: [SlotStyle.resolve] reads the skin's chrome
/// (`window`, `slot`, `bands`) and the slot geometry; the widget layer
/// only paints it.
class SlotStyle {
  /// Outer radius of the slot clip/border.
  final BorderRadius radius;

  /// Thin ring width kept for skins that ship no window band.
  final double border;

  /// Frame colour: the skin window colour for themed skins.
  final Color frameColor;

  /// Width the empty-slot border uses on skins without a band.
  final double frameWidth;

  /// Band painted around every slot (0 = none). Themed skins paint the
  /// skin window frame; plain paints nothing.
  final double frameBand;

  /// Empty-slot fill.
  final Color fillColor;

  /// Empty-slot plus glyph colour and optional painted-cross size.
  final Color plusColor;
  final double? plusSizePx;

  /// Plus bar thickness as a fraction of its arm.
  final double plusBar;

  /// Light backgrounds hide the empty-slot border on legacy skins.
  final bool showEmptyBorder;

  /// Paint the hairline border around an empty slot. Only skins that ship
  /// `slot` chrome draw one: legacy skins show the window band alone (the
  /// ref captures have no cream ring), so a zero-width `window` (`film`,
  /// `confetti_party`) leaves an unframed slot.
  final bool strokeEmptyBorder;

  /// Themed skins (`bands`) carry the skin window frame and decor.
  final bool themed;

  /// Plain skin: rounded plus bars with a darker core.
  final bool plain;

  /// Soft drop shadow behind the window, in px (0 = none). Only the
  /// legacy skins that author `window.shadow` ask for it.
  final double shadow;

  /// Outer rim of the themed window band, in px, and its colour. 57 of the
  /// 77 themed skins author `rimWidth` with a `rimColor` that differs from
  /// the frame colour; the rim sits outside the frame colour.
  final double rimWidth;
  final Color rimColor;

  /// `window.colors` when the skin authors more than one, i.e. the band is
  /// a gradient across its thickness (outer stop first). Null on the
  /// single-colour skins, where [frameColor] paints the whole band.
  ///
  /// 5 of the 77 themed skins ship 3 stops (`trick_or_treat`, `boo`,
  /// `friendsgiving`, `rainbow_days`, `party_time`). Interpolating across
  /// the band thickness is unverified against the original app: every
  /// reference capture is a single-colour skin, so the rule is data-driven
  /// and pinned by `test/skin_dressing_test.dart`.
  final List<Color>? frameStops;

  /// `window.shape` of a themed skin: rect, round, wavy, scallop or cloud.
  /// Null for plain/legacy skins (drawn as a rounded rectangle).
  final String? shape;

  const SlotStyle({
    required this.radius,
    required this.border,
    required this.frameColor,
    required this.frameWidth,
    required this.frameBand,
    required this.fillColor,
    required this.plusColor,
    required this.plusSizePx,
    required this.plusBar,
    required this.showEmptyBorder,
    this.strokeEmptyBorder = false,
    required this.themed,
    required this.plain,
    this.shadow = 0,
    this.rimWidth = 0,
    this.rimColor = slotFrameCream,
    this.frameStops,
    this.shape,
  });

  factory SlotStyle.resolve({
    required LayoutTemplate layout,
    required SkinDef skin,
    required SlotGeometry geometry,
    required double scale,
    required bool selected,
    Color? backgroundOverride,
    /// Panel mini: empty slots get the original tile tint (white 16% over the
    /// body; plain is #DEDEDE) instead of the canvas 7%.
    bool thumbnail = false,
  }) {
    final chrome = skin.raw['slot'] is Map ? skin.raw['slot'] as Map : null;
    final win = skin.raw['window'] as Map?;
    final shape = win?['shape'] as String?;
    final themed = skin.raw['bands'] is Map;
    /// The plain skin ships neither a window nor slot chrome: no frame,
    /// grey fill, grey cross — measured on the original app.
    final plain = win == null && chrome == null;
    final swPx = geometry.w * scale;
    final shPx = geometry.h * scale;
    final shortPx = math.min(swPx, shPx);
    // `cornerRadius: 0` in a layout JSON means "not authored", not
    // "square corners": the original app rounds every slot, 96 design
    // units on polaroid_1's 912-unit slot, for the plain skin too.
    // `round` and `cloud` windows are rounder than the measured default:
    // Spooky Night (round) reads ~0.14 of the slot's short side and the
    // Thanksgiving/cloud window ~0.10, against 0.066 on the rect skins.
    final shapeRadius = switch (shape) {
      'round' => 0.14,
      'cloud' => 0.10,
      _ => kSlotRadiusFactor,
    };
    var radius = geometry.cornerRadius > 0
        ? BorderRadius.all(geometry.toSlotRect().displayRadius(scale))
        : BorderRadius.circular(
            shortPx * (plain ? kPlainRadiusFactor : shapeRadius));
    final border = (swPx * 0.012).clamp(2.0, 5.0);
    final bg = backgroundOverride ?? skin.background;
    final light = bg.computeLuminance() > 0.6;

    var frameColor = slotFrameCream;
    var frameWidth = border.toDouble();
    var frameBand = themed ? border.toDouble() : 0.0;
    var fillColor = light ? const Color(0xFFEAEAEA) : const Color(0x00000000);
    var plusColor = light ? const Color(0xFFBDBDBD) : slotFrameCream;
    var plusBar = kThemedPlusBar;
    var showWindowBorder = false;
    var strokeEmptyBorder = false;
    var shadow = 0.0;
    var rimWidth = 0.0;
    var rimColor = slotFrameCream;
    List<Color>? frameStops;
    // Fractions of the design; multiplied by the slot's own short side
    // where the band is drawn.
    final winW = (win?['width'] as num?)?.toDouble() ?? 0;
    final rimW = (win?['rimWidth'] as num?)?.toDouble() ?? 0;
    if (themed) {
      final winColors = win?['colors'] as List?;
      final stops = <Color>[
        if (winColors != null)
          for (final c in winColors)
            if (c is String) parseHex(c, slotFrameCream),
      ];
      frameColor = parseHex(
        (winColors != null && winColors.isNotEmpty
                ? winColors.first as String?
                : null) ??
            win?['color'] as String?,
        slotFrameCream,
      );
      if (stops.length > 1) {
        frameStops = [
          for (final c in stops) c.withValues(alpha: 1.0),
        ];
      }
      // The band follows the *slot*, not the canvas: a canvas-short-side
      // fraction drew 12.2 design on every layout, so grids came out
      // 2.4x too heavy. The original's band is `(window.width +
      // window.rimWidth) * slotShort + 1` design: the 1280 px capture of
      // `strip_classic_3` on `merry_christmas` measures 5.77 against 5.82
      // from the formula, and a 1.25 gain would draw 7.02.
      final slotShort = math.min(geometry.w, geometry.h);
      frameWidth = ((winW + rimW) * slotShort + 1.0) * scale;
      // The slot frame is opaque cream in the original app (its border
      // measures r>215 on the Thanksgiving skin); the old 0.65 alpha
      // left it dark and mottled against the maroon fill, and it fell
      // below the cream threshold in pixel checks.
      frameColor = frameColor.withValues(alpha: 1.0);
      frameBand = frameWidth;
      // SkinThumbMini draws 600 design units into ~70 px, so a 3.5-unit
      // band (thankful, film_roll, little_moments) renders under half a
      // pixel and vanishes; 8 design ≈ 0.9 px keeps the frame readable.
      if (thumbnail) frameBand = math.max(frameBand, 8.0);
      // Original: empty themed slot = body +7% white on the canvas
      // (`#B3202C`→`#B8303B`), +16% in the panel minis (`#B3202C`→`#BF444E`,
      // `#3B1F6E`→`#5A4385`) — `ref_colour_panel/README.md`.
      fillColor = Color.alphaBlend(
        Color(thumbnail ? 0x29FFFFFF : 0x12FFFFFF),
        bg,
      );
      plusColor = const Color(0xFFFFFFFF);
      // `rimWidth` is the outer part of that band and paints in `rimColor`;
      // the frame colour only covers the part `window.width` asks for.
      if (rimW > 0 && winW + rimW > 0) {
        rimWidth = frameWidth * (rimW / (winW + rimW));
        rimColor = parseHex(win?['rimColor'] as String?, slotFrameCream)
            .withValues(alpha: 1.0);
      }
    }
    double? plusSizePx;
    if (plain) {
      fillColor = thumbnail ? const Color(0xFFDEDEDE) : kPlainSlotFill;
      plusColor = kPlainPlusColor;
      plusSizePx = kPlainPlusFactor * shortPx;
      plusBar = kPlainPlusBar;
      frameWidth = 0;
      frameBand = 0;
    } else if (!themed && win != null) {
      // The baked-in `skins.json` skins ship a `window` as well, and the
      // original draws that frame around every photo window for them too.
      // This path used to read `window` only for `bands` skins, so all 15
      // legacy skins rendered with no photo frame at all. Their sizes are
      // fractions of the canvas's shorter side (skins.json `_comment`),
      // not of the slot like the band above.
      final canvasShort = math.min(layout.canvasW, layout.canvasH);
      final legacyBand = (winW + rimW) * canvasShort * scale;
      if (legacyBand > 0) {
        frameColor = parseHex(win['color'] as String?, slotFrameCream)
            .withValues(alpha: 1.0);
        frameBand = legacyBand;
        // Empty slots carry the same window: the band is only painted when
        // `showEmptyBorder` asks for it.
        showWindowBorder = true;
      }
      // Legacy slots are square when the layout authors no `cornerRadius`:
      // the 12 ref captures show a square corner on every slot (the 0.066
      // default is the *themed* window's radius).
      if (geometry.cornerRadius <= 0) radius = BorderRadius.zero;
      // Empty legacy slots are the skin background nudged away from itself,
      // and the cross follows the same rule — not a grey fill.
      fillColor = Color.alphaBlend(light ? kLegacyFillShade : kLegacyFillTint, bg);
      plusColor = Color.alphaBlend(
          light ? kLegacyPlusShade : kLegacyPlusTint, bg);
      plusSizePx = kPlainPlusFactor * shortPx;
      plusBar = kLegacyPlusBar;
      // `window.shadow` (notebook, cream_paper) is a soft shadow behind
      // the window, sized like every other skins.json length: a fraction
      // of the canvas short side.
      final shadowFrac = (win['shadow'] as num?)?.toDouble() ?? 0;
      if (shadowFrac > 0) shadow = shadowFrac * canvasShort * scale;
    }
    if (chrome != null) {
      strokeEmptyBorder = true;
      // Skin chrome: opaque fill (pattern must not show through), full
      // alpha border and plus. Themed skins keep the window width — the
      // chrome's 1.2px borderWidth would clobber it into a hairline.
      fillColor = parseHex(chrome['fill'] as String?, fillColor);
      frameColor = parseHex(chrome['borderColor'] as String?, frameColor);
      if (!themed) {
        final thin =
            ((chrome['borderWidth'] as num?)?.toDouble() ?? 1.2) * scale;
        frameWidth = thin < 1.0 ? 1.0 : thin;
        frameBand = frameWidth;
      }
      final plusOpacity = ((chrome['plusOpacity'] as num?)?.toDouble() ?? 0.45)
          .clamp(0.0, 1.0)
          .toDouble();
      plusColor = const Color(0xFFFFFFFF).withValues(alpha: plusOpacity);
      plusSizePx = kPlusSlotFactor * shortPx;
    }

    return SlotStyle(
      radius: radius,
      border: border.toDouble(),
      frameColor: frameColor,
      frameWidth: frameWidth,
      frameBand: frameBand,
      fillColor: fillColor,
      plusColor: plusColor,
      plusSizePx: plusSizePx,
      plusBar: plusBar,
      showEmptyBorder:
          !plain && (showWindowBorder || !(light && !selected && !themed)),
      strokeEmptyBorder: strokeEmptyBorder,
      themed: themed,
      plain: plain,
      shadow: shadow,
      rimWidth: rimWidth,
      rimColor: rimColor,
      frameStops: frameStops,
      shape: shape,
    );
  }
}
