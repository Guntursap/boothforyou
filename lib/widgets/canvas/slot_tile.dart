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
    final content = filled
        ? child!
        : hideChrome
        ? const SizedBox.expand()
        : Container(
            decoration: BoxDecoration(
              color: style.fillColor,
              borderRadius: radius,
              border: style.showEmptyBorder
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
                  ? PlusMark(size: style.plusSizePx!, color: style.plusColor)
                  : Text(
                      '+',
                      style: TextStyle(color: style.plusColor, fontSize: 28),
                    ),
            ),
          );

    // Gestures stay axis-aligned on the unrotated box.
    Widget visual = Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        border: (filled || selected) && !hideChrome
            ? Border.all(
                color: selected ? slotSelectionOrange : slotFrameCream,
                width: selected ? style.border + 1 : style.border,
              )
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: content,
    );
    if (style.ringWidth > 0) {
      // Plate outline band outside the frame: painted inside the same
      // rect, so the slot never grows past its measured box.
      visual = Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.all(
            Radius.circular(radius.topLeft.x + style.ringWidth),
          ),
          border: Border.all(color: style.ringColor, width: style.ringWidth),
        ),
        padding: EdgeInsets.all(style.ringWidth),
        child: visual,
      );
    }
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
