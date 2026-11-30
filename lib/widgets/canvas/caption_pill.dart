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
    // Height is the pill's own content: forcing [c.h] clipped the date
    // glyphs in half (the padding plus the font needs more than the
    // measured 50 design units). [c.y] already lands on the pill's top
    // edge, so the box grows downwards like the original.
    return Positioned(
      left: c.x * scale,
      top: c.y * scale,
      width: c.w * scale,
      child: Center(
        child: Container(
          padding: EdgeInsets.symmetric(
            // The original app's date pill hugs the text (~233x49 design
            // units on polaroid_1). Authored in design units and scaled:
            // a pixel-space clamp floor of 6px ate 30 units of the 236
            // unit pill and wrapped "29 Nov 2026" onto two lines.
            horizontal: (c.fontSize * 0.28) * scale,
            // Vertical 0.16 of the font plus a tight line box below: the
            // pill measures 45 design units on polaroid_1 and 42 on
            // grid_quad_card_4, exactly the original's 45 and 42.
            vertical: (c.fontSize * 0.16) * scale,
          ),
          decoration: BoxDecoration(
            color: plateColor ?? Colors.white,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            text,
            maxLines: 1,
            softWrap: false,
            textAlign: align,
            style: TextStyle(
              // Tight line box: the default 1.2 leading alone made the
              // pill taller than the original on every layout.
              height: 1.05,
              fontSize: (c.fontSize * scale).clamp(6.0, 40.0),
              letterSpacing: c.letterSpacing * scale,
              color: colorOverride ?? (c.useAccent ? accent : Colors.black87),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
