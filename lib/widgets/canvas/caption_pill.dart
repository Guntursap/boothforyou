import 'package:flutter/material.dart';

import '../../core/catalogue/models.dart';

/// Date pill rendered on the canvas at [caption]'s resolved rect.
///
/// Pure view: no skin/layout lookups; [plateColor] and [accent] are
/// resolved by the caller.
class CaptionPill extends StatelessWidget {
  final CaptionDef caption;
  final String text;
  final double scale;

  /// "Warna tanggal" override; null = caption default.
  final Color? colorOverride;

  /// Pill background (skin plate color); null = white.
  final Color? plateColor;

  /// Skin accent, used when the caption asks for `useAccent`.
  final Color accent;

  const CaptionPill({
    super.key,
    required this.caption,
    required this.text,
    required this.scale,
    required this.accent,
    this.colorOverride,
    this.plateColor,
  });

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    final c = caption;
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
            color: plateColor ?? Colors.white,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            text,
            textAlign: align,
            style: TextStyle(
              fontSize: (c.fontSize * scale).clamp(6.0, 40.0),
              letterSpacing: c.letterSpacing * scale,
              color: colorOverride ??
                  (c.useAccent ? accent : Colors.black87),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
