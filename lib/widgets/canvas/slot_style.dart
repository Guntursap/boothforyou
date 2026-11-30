import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/catalogue/models.dart';
import 'slot_geometry.dart';

/// Frame cream used by filled slots and the default empty-slot border.
const slotFrameCream = Color(0xFFF5E8D5);

/// Selection ring color.
const slotSelectionOrange = Color(0xFFF0A35E);

/// Painted plus arm, as a fraction of the slot's short side. Measured on
/// the original app: 186 design units on polaroid_1's 912x759 slot.
const kPlusSlotFactor = 0.245;

/// Corner radius of a slot the layout left unauthored, as a fraction of
/// the slot's short side. Measured on the original app by the straight
/// span of each cream edge: polaroid_1's arcs start 48-55 design units in
/// from a 912x761 box (the 0.09 default drew 82), Story's ~62 on a
/// 908-unit slot.
const kSlotRadiusFactor = 0.066;

/// How one slot should be framed and filled.
///
/// Pure value object: [SlotStyle.resolve] reads the skin's chrome
/// (`window`, `slot`, `bands`) and the slot geometry; the widget layer
/// only paints it.
class SlotStyle {
  /// Outer radius of the slot clip/border.
  final BorderRadius radius;

  /// Border width for filled (and selected) slots.
  final double border;

  /// Empty-slot border color and width.
  final Color frameColor;
  final double frameWidth;

  /// Empty-slot fill.
  final Color fillColor;

  /// Empty-slot plus glyph color and optional painted-cross size.
  final Color plusColor;
  final double? plusSizePx;

  /// Light backgrounds hide the empty-slot border on old skins.
  final bool showEmptyBorder;

  /// New-engine skins (`bands`) draw a skin window frame.
  final bool newEngine;

  /// Outer plate ring painted outside the frame (0 = no ring). Only skins
  /// whose window has no frame of its own get one.
  final double ringWidth;
  final Color ringColor;

  const SlotStyle({
    required this.radius,
    required this.border,
    required this.frameColor,
    required this.frameWidth,
    required this.fillColor,
    required this.plusColor,
    required this.plusSizePx,
    required this.showEmptyBorder,
    required this.newEngine,
    this.ringWidth = 0,
    this.ringColor = slotFrameCream,
  });

  factory SlotStyle.resolve({
    required LayoutTemplate layout,
    required SkinDef skin,
    required SlotGeometry geometry,
    required double scale,
    required bool selected,
    Color? backgroundOverride,
  }) {
    final chrome = skin.raw['slot'] is Map ? skin.raw['slot'] as Map : null;
    final newEngine = skin.raw['bands'] is Map;
    final shortSide =
        (layout.canvasW < layout.canvasH ? layout.canvasW : layout.canvasH)
            .toDouble();
    final swPx = geometry.w * scale;
    final shPx = geometry.h * scale;
    // `cornerRadius: 0` in a layout JSON means "not authored", not
    // "square corners": the original app rounds every slot, 96 design
    // units on polaroid_1's 912-unit slot.
    final radius = geometry.overridesChrome && chrome != null
        ? BorderRadius.circular(
            ((chrome['cornerRadius'] as num?)?.toDouble() ?? 10.0) * scale,
          )
        : newEngine && geometry.cornerRadius <= 0
        ? BorderRadius.circular(math.min(swPx, shPx) * kSlotRadiusFactor)
        : BorderRadius.all(geometry.toSlotRect().displayRadius(scale));
    final border = (swPx * 0.012).clamp(2.0, 5.0);
    final bg = backgroundOverride ?? skin.background;
    final light = bg.computeLuminance() > 0.6;

    // New-engine frame: window color/translucency, width from window+rim.
    var frameColor = slotFrameCream;
    var frameWidth = border;
    var fillColor = light ? const Color(0xFFEAEAEA) : const Color(0x00000000);
    var plusColor = light ? const Color(0xFFBDBDBD) : slotFrameCream;
    final win = skin.raw['window'] as Map?;
    // Fractions of the design; multiplied by the slot's own short side
    // where the band is drawn.
    final winW = (win?['width'] as num?)?.toDouble() ?? 0;
    final rimW = (win?['rimWidth'] as num?)?.toDouble() ?? 0;
    if (newEngine) {
      final winColors = win?['colors'] as List?;
      frameColor = parseHex(
        (winColors != null && winColors.isNotEmpty
                ? winColors.first as String?
                : null) ??
            win?['color'] as String?,
        slotFrameCream,
      );
      // The band follows the *slot*, not the canvas: measured cream
      // thickness 9.9 design on polaroid_1's 912x761 slot, 5.0 on
      // grid_quad_card_4's 483x347 and 5.0 on grid_pair_2's 1000x394.
      // window.width * slot short side + 1 design lands 9.9 / 5.1 / 5.6.
      // A canvas-short-side fraction drew 12.2 design on every layout, so
      // grids came out 2.4x too heavy.
      final slotShort = math.min(geometry.w, geometry.h);
      frameWidth = math.max(
        1.5,
        ((winW + rimW) * slotShort + 1.0) * scale,
      );
      // The slot frame is opaque cream in the original app (its border
      // measures r>215 on the Thanksgiving skin); the old 0.65 alpha
      // left it dark and mottled against the maroon fill, and it fell
      // below the cream threshold in pixel checks.
      frameColor = frameColor.withValues(alpha: 1.0);
      fillColor = const Color(0x00000000);
      plusColor = const Color(0xFFFFFFFF);
    }
    double? plusSizePx;
    if (chrome != null) {
      // Skin chrome: opaque fill (pattern must not show through), full
      // alpha border, scaled thin width and plus. For new-engine skins
      // the frame width stays the window width (~7 design px, measured
      // on the original app) — the chrome's 1.2px borderWidth would
      // clobber it into a hairline. The chrome override only applies
      // to old skins without bands.
      fillColor = parseHex(chrome['fill'] as String?, fillColor);
      frameColor = parseHex(chrome['borderColor'] as String?, frameColor);
      if (!newEngine) {
        final thin =
            ((chrome['borderWidth'] as num?)?.toDouble() ?? 1.2) * scale;
        frameWidth = thin < 1.0 ? 1.0 : thin;
      }
      final plusOpacity = ((chrome['plusOpacity'] as num?)?.toDouble() ?? 0.45)
          .clamp(0.0, 1.0)
          .toDouble();
      plusColor = const Color(0xFFFFFFFF).withValues(alpha: plusOpacity);
      // The ref plus arm spans 186 design units on polaroid_1's 912x759
      // slot, i.e. 0.245 of the short side (0.204 of the width). Reading
      // `plusSize` as a percentage of the short side (28/100 * 0.79 =
      // 0.22) drew a cross a quarter too small; the glyph's ink box is not
      // the painted cross, so the painted size is measured directly.
      plusSizePx = kPlusSlotFactor * math.min(swPx, shPx);
    }

    // Outer plate ring: the skin's own plate outline, which the original
    // draws as a single ~10-design cream band when the window has no frame
    // of its own. A ring outside a 12.6-design window frame would double
    // that band (19.8 against the measured 10.5).
    var ringWidth = 0.0;
    var ringColor = frameColor;
    final plate = skin.raw['plate'];
    if (newEngine && plate is Map && winW <= 0) {
      final outW =
          ((plate['outlineWidth'] as num?)?.toDouble() ?? 0) * shortSide;
      if (outW > 0) {
        ringWidth = math.max(1.0, outW * scale);
        ringColor = parseHex(plate['color'] as String?, frameColor);
      }
    }

    return SlotStyle(
      radius: radius,
      border: border.toDouble(),
      frameColor: frameColor,
      frameWidth: frameWidth,
      fillColor: fillColor,
      plusColor: plusColor,
      plusSizePx: plusSizePx,
      showEmptyBorder: !(light && !selected && !newEngine),
      newEngine: newEngine,
      ringWidth: ringWidth,
      ringColor: ringColor,
    );
  }
}
