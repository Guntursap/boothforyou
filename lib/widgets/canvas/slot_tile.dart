import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'plus_mark.dart';
import 'slot_geometry.dart';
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
    final band = !hideChrome &&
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
              border: style.showEmptyBorder && !style.themed
                  ? Border.all(
                      color: selected ? slotSelectionOrange : style.frameColor,
                      width: selected ? style.frameWidth + 1 : style.frameWidth,
                    )
                  : null,
            ),
            child: Center(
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
                      style: TextStyle(color: style.plusColor, fontSize: 28),
                    ),
            ),
          );
    Widget visual = Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: ClipRRect(
            borderRadius: BorderRadius.all(
              Radius.circular(math.max(0.0, radius.topLeft.x - band)),
            ),
            child: content,
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _SlotBandPainter(
                radius: Radius.circular(radius.topLeft.x),
                width: band,
                // `frameColor` carries the skin's window colour on every
                // band-painting skin; plain paints no band.
                color: selected ? slotSelectionOrange : style.frameColor,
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

/// Cream band centred on the slot edge; half of it lies outside the slot
/// rect, exactly like the original app's window frame.
class _SlotBandPainter extends CustomPainter {
  final Radius radius;
  final double width;
  final Color color;
  const _SlotBandPainter({
    required this.radius,
    required this.width,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (width <= 0) return;
    final rect = Rect.fromLTWH(
      width / 2,
      width / 2,
      size.width - width,
      size.height - width,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect,
        Radius.circular(math.max(0.0, radius.x - width / 2)),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _SlotBandPainter old) =>
      old.width != width || old.color != color || old.radius != radius;
}
