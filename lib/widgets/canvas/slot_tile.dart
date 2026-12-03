import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'plus_mark.dart';
import 'slot_geometry.dart';
import 'slot_shape.dart';
import 'slot_style.dart';

/// One canvas slot: outer clip/border, empty-state fill or photo child,
/// and the per-slot pan/zoom gestures.
///
/// Pure view: all geometry and colors come from [SlotGeometry] and
/// [SlotStyle]; content is supplied by the caller.
class SlotTile extends StatelessWidget {
  final SlotGeometry geometry;
  final SlotStyle style;
  final double scale;
  final bool filled;
  final bool selected;
  final bool hideChrome;

  /// Panel mini: draws the empty-slot frame and fill but no plus.
  final bool thumbnail;

  /// Filled-slot content (photo). Null = empty slot.
  final Widget? child;

  final VoidCallback? onTap;
  final GestureScaleStartCallback? onScaleStart;
  final GestureScaleUpdateCallback? onScaleUpdate;
  final GestureScaleEndCallback? onScaleEnd;

  const SlotTile({
    super.key,
    required this.geometry,
    required this.style,
    required this.scale,
    required this.filled,
    required this.selected,
    required this.hideChrome,
    this.thumbnail = false,
    this.child,
    this.onTap,
    this.onScaleStart,
    this.onScaleUpdate,
    this.onScaleEnd,
  });

  @override
  Widget build(BuildContext context) {
    final swPx = geometry.w * scale;
    final shPx = geometry.h * scale;
    final radius = style.radius;
    // The band straddles the slot edge, so it is painted outside the clip
    // (a Border inside a Clip.antiAlias container lost half of its stroke:
    // a 10-design band rendered as 2.5 on the stored captures). Plain
    // skins paint none at all.
    final band =
        !hideChrome &&
            style.frameBand > 0 &&
            (filled || selected || style.showEmptyBorder)
        ? (selected ? style.frameBand + 1 : style.frameBand)
        : 0.0;
    final content = filled
        ? child!
        : hideChrome
        ? const SizedBox.expand()
        : Container(
            decoration: BoxDecoration(
              color: style.fillColor,
              borderRadius: radius,
              border: style.showEmptyBorder &&
                      style.strokeEmptyBorder &&
                      !style.themed
                  ? Border.all(
                      color: selected ? slotSelectionOrange : style.frameColor,
                      width: selected ? style.frameWidth + 1 : style.frameWidth,
                    )
                  : null,
            ),
            child: thumbnail
                ? null
                : Center(
                    // Skin-chrome slots get a painted cross whose arm
                    // length is `plusSize` (percent of the slot); other
                    // skins keep the plain text plus.
                    child: style.plusSizePx != null
                        ? PlusMark(
                            size: style.plusSizePx!,
                            color: style.plusColor,
                            bar: style.plusBar,
                            rounded: style.plain,
                            core: style.plain ? kPlainPlusCore : null,
                          )
                        : Text(
                            '+',
                            style: TextStyle(
                              color: style.plusColor,
                              fontSize: 28,
                            ),
                          ),
                  ),
          );
    Widget visual = Stack(
      clipBehavior: Clip.none,
      children: [
        // `window.shadow` skins (notebook, cream_paper) cast a soft shadow
        // behind the window, so it paints under the content and may bleed
        // outside the slot rect (`clipBehavior: Clip.none`).
        if (style.shadow > 0)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _SlotShadowPainter(
                  radius: radius.topLeft.x,
                  blur: style.shadow,
                ),
              ),
            ),
          ),
        Positioned.fill(
          child: ClipPath(
            clipper: _SlotShapeClipper(
              shape: style.shape,
              radius: math.max(0.0, radius.topLeft.x - band),
              inset: band,
              scale: scale,
            ),
            child: content,
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _SlotBandPainter(
                radius: Radius.circular(radius.topLeft.x),
                shape: style.shape,
                scale: scale,
                width: band,
                // `frameColor` carries the skin's window colour on every
                // band-painting skin; plain paints no band.
                color: selected ? slotSelectionOrange : style.frameColor,
                stops: selected ? null : style.frameStops,
                rimWidth: selected ? 0 : style.rimWidth,
                rimColor: style.rimColor,
              ),
            ),
          ),
        ),
      ],
    );
    return Positioned(
      left: geometry.x * scale,
      top: geometry.y * scale,
      width: swPx,
      height: shPx,
      child: GestureDetector(
        // Opaque: filled photos paint without hit-testing, so the
        // detector must claim its own rect (empty slots hit via '+').
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onScaleStart: filled ? onScaleStart : null,
        onScaleUpdate: filled ? onScaleUpdate : null,
        onScaleEnd: filled ? onScaleEnd : null,
        child: geometry.rotation == 0
            ? visual
            : Transform.rotate(
                angle: geometry.rotation * math.pi / 180,
                alignment: Alignment.center,
                child: visual,
              ),
      ),
    );
  }
}

/// Soft drop shadow behind one window, `window.shadow` design units wide.
class _SlotShadowPainter extends CustomPainter {
  final double radius;
  final double blur;
  const _SlotShadowPainter({required this.radius, required this.blur});

  @override
  void paint(Canvas canvas, Size size) {
    // Offset far enough that the fringe clears the opaque window band and
    // the clip: the shadow reads as a soft edge below/around the photo.
    final dy = blur * 0.9;
    final rect = Rect.fromLTWH(0, dy, size.width, size.height);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(math.max(0, radius))),
      Paint()
        ..color = const Color(0x22000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur * 0.8),
    );
  }

  @override
  bool shouldRepaint(covariant _SlotShadowPainter old) =>
      old.radius != radius || old.blur != blur;
}

/// Cream band centred on the slot edge; half of it lies outside the slot
/// rect, exactly like the original app's window frame.
class _SlotBandPainter extends CustomPainter {
  final Radius radius;
  final String? shape;
  final double scale;
  final double width;
  final Color color;

  /// `window.colors` of a multi-stop skin; paints the frame part as rings
  /// interpolated across the band thickness (outer stop first) instead of
  /// [color].
  final List<Color>? stops;

  /// Outer part of the band, painted in [rimColor] (`window.rimWidth`).
  final double rimWidth;
  final Color rimColor;

  const _SlotBandPainter({
    required this.radius,
    required this.shape,
    required this.scale,
    required this.width,
    required this.color,
    this.stops,
    this.rimWidth = 0,
    this.rimColor = slotFrameCream,
  });

  void _ring(Canvas canvas, Size size, double w, double inset, Color col) {
    final rect = Rect.fromLTWH(
      inset + w / 2,
      inset + w / 2,
      size.width - inset * 2 - w,
      size.height - inset * 2 - w,
    );
    canvas.drawPath(
      slotShapePath(
        rect: rect,
        shape: shape,
        radius: math.max(0.0, radius.x - inset - w / 2),
        scale: scale,
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..color = col,
    );
  }

  /// Colour at [t] of the band thickness (0 = outer edge, 1 = inner).
  Color _stop(double t) {
    final list = stops!;
    final n = list.length - 1;
    final x = (t * n).clamp(0.0, n.toDouble());
    final i = x.floor().clamp(0, n - 1);
    return Color.lerp(list[i], list[i + 1], x - i)!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (width <= 0) return;
    final rim = rimWidth.clamp(0.0, width);
    if (rim > 0) _ring(canvas, size, rim, 0, rimColor);
    final frame = width - rim;
    if (frame <= 0) return;
    if (stops == null || stops!.length < 2) {
      _ring(canvas, size, frame, rim, color);
      return;
    }
    // `drawRRect` can only stroke one colour, and a `Gradient.linear`
    // shader would run along one axis instead of across the band on every
    // edge, so the frame is drawn as concentric rings: each one covers an
    // eighth of the thickness in its interpolated colour.
    const steps = 8;
    final ring = frame / steps;
    for (var i = 0; i < steps; i++) {
      _ring(
        canvas,
        size,
        // +0.5 closes the antialiased seam between rings.
        ring + 0.5,
        rim + ring * i,
        _stop((i + 0.5) / steps),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SlotBandPainter old) =>
      old.width != width ||
      old.color != color ||
      old.radius != radius ||
      old.shape != shape ||
      old.scale != scale ||
      old.rimWidth != rimWidth ||
      old.rimColor != rimColor ||
      !listEquals(old.stops, stops);
}


/// Clips a slot's content to the skin's window shape, inset by the band.
class _SlotShapeClipper extends CustomClipper<Path> {
  final String? shape;
  final double radius;
  final double inset;
  final double scale;

  const _SlotShapeClipper({
    required this.shape,
    required this.radius,
    required this.inset,
    required this.scale,
  });

  @override
  Path getClip(Size size) => slotShapePath(
        rect: Rect.fromLTWH(
          inset,
          inset,
          math.max(0, size.width - inset * 2),
          math.max(0, size.height - inset * 2),
        ),
        shape: shape,
        radius: radius,
        scale: scale,
      );

  @override
  bool shouldReclip(covariant _SlotShapeClipper old) =>
      old.shape != shape ||
      old.radius != radius ||
      old.inset != inset ||
      old.scale != scale;
}
