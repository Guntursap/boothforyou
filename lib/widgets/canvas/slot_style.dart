import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/catalogue/models.dart';
import 'slot_geometry.dart';

/// Frame cream used by filled slots and the default empty-slot border.
const slotFrameCream = Color(0xFFF5E8D5);

/// Selection ring color.
const slotSelectionOrange = Color(0xFFF0A35E);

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
  });

  factory SlotStyle.resolve({
    required LayoutTemplate layout,
    required SkinDef skin,
    required SlotGeometry geometry,
    required double scale,
    required bool selected,
    Color? backgroundOverride,
  }) {
    final chrome = skin.raw['slot'] is Map
        ? skin.raw['slot'] as Map
        : null;
    final newEngine = skin.raw['bands'] is Map;
    final shortSide = (layout.canvasW < layout.canvasH
            ? layout.canvasW
            : layout.canvasH)
        .toDouble();
    final radius = geometry.overridesChrome && chrome != null
        ? BorderRadius.circular(
            ((chrome['cornerRadius'] as num?)?.toDouble() ?? 10.0) * scale)
        : BorderRadius.all(geometry.toSlotRect().displayRadius(scale));
    final swPx = geometry.w * scale;
    final border = (swPx * 0.012).clamp(2.0, 5.0);
    final bg = backgroundOverride ?? skin.background;
    final light = bg.computeLuminance() > 0.6;

    // New-engine frame: window color/translucency, width from window+rim.
    var frameColor = slotFrameCream;
    var frameWidth = border;
    var fillColor =
        light ? const Color(0xFFEAEAEA) : const Color(0x00000000);
    var plusColor = light ? const Color(0xFFBDBDBD) : slotFrameCream;
    if (newEngine) {
      final win = skin.raw['window'] as Map?;
      final winColors = win?['colors'] as List?;
      frameColor = parseHex(
        (winColors != null && winColors.isNotEmpty
                ? winColors.first as String?
                : null) ??
            win?['color'] as String?,
        slotFrameCream,
      );
      // The window fraction is of the skin's design width (600), not
      // the canvas short side: 0.01167 * 600 = 7 design px, and the
      // original app's slot border measures ~7 design px thick (Story
      // top border 337-344). Using shortSide (1080) gives 12.6px,
      // and the slot-chrome override below used to clobber this with
      // the 1.2px borderWidth, leaving a hairline frame.
      final bands = skin.raw['bands'] as Map?;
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
      final plusOpacity =
          ((chrome['plusOpacity'] as num?)?.toDouble() ?? 0.45)
              .clamp(0.0, 1.0)
              .toDouble();
      plusColor =
          const Color(0xFFFFFFFF).withValues(alpha: plusOpacity);
      // `plusSize` is the '+' font size as a percentage of the slot's
      // smaller side, not design px: treating it as design px
      // (28 * scale ≈ 14px on a phone) renders a barely visible
      // speck. The glyph's ink box is ~79% of the font size, so the
      // painted cross arm is plusSize * 0.79 ≈ 22% of the slot's
      // smaller side (measured 0.19-0.23 across strip/grid/story
      // layouts in the original app).
      plusSizePx =
          (((chrome['plusSize'] as num?)?.toDouble() ?? 28.0) / 100) *
              0.79 *
              math.min(swPx, geometry.h * scale);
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
    );
  }
}
