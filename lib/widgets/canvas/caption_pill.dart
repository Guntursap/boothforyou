import 'package:material_ui/material_ui.dart';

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

  /// Skin ber-`plate` menggambar tanggal di dalam pill plate; skin tanpa
  /// plate (legacy `seoul_pastel`, tema `film_roll`/`starry_night`) menulis
  /// teksnya langsung di atas kanvas — capture app asli tidak punya pill
  /// untuk mereka, termasuk skin tema yang selalu ber-`bands`.
  final bool themed;

  const CaptionPill({
    super.key,
    required this.caption,
    required this.text,
    required this.scale,
    required this.accent,
    this.colorOverride,
    this.plateColor,
    this.themed = true,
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
    // The original app centres the date inside the caption rect: measured
    // on the plain captures, the glyph box's vertical centre sits on
    // `c.y + c.h/2` within 2-4 design units on every layout, including
    // the themed skins whose caption rect is already centre-derived.
    // Horizontally it follows `align` (left captions start at `c.x`).
    final xAlign = switch (c.align) {
      'left' => -1.0,
      'right' => 1.0,
      _ => 0.0,
    };
    final body = _text(align, c);
    return Positioned(
      left: c.x * scale,
      top: c.y * scale,
      width: c.w * scale,
      height: c.h * scale,
      child: Align(
        alignment: Alignment(xAlign, 0),
        child: themed
            ? Container(
                padding: EdgeInsets.symmetric(
                  // The original app's date pill hugs the text (~233x49
                  // design units on polaroid_1). Authored in design units
                  // and scaled: a pixel-space clamp floor of 6px ate 30
                  // units of the 236 unit pill and wrapped "29 Nov 2026"
                  // onto two lines. Left/right captions start at `c.x`;
                  // padding would shift the glyph 9 design units right
                  // (measured on grid_quad_card_4).
                  horizontal:
                      (c.align == 'center' ? c.fontSize * 0.28 : 0) * scale,
                  // Vertical 0.16 of the font plus a tight line box below:
                  // the pill measures 45 design units on polaroid_1 and 42
                  // on grid_quad_card_4, exactly the original's 45 and 42.
                  vertical: (c.fontSize * 0.16) * scale,
                ),
                decoration: BoxDecoration(
                  color: plateColor ?? Colors.white,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: body,
              )
            : body,
      ),
    );
  }

  Widget _text(TextAlign align, CaptionDef c) => Text(
    text,
    maxLines: 1,
    softWrap: false,
    textAlign: align,
    style: TextStyle(
      // Tight line box: the default 1.2 leading alone made the pill
      // taller than the original on every layout.
      height: 1.05,
      // No pixel clamp: the caption size is already resolved per canvas
      // (font = skin font * artwork scale). A 6px floor made the
      // landscape pill 2.5x its measured 16.6 design height, because
      // 12 design units * 0.2 canvas scale is 2.4px.
      fontSize: c.fontSize * scale,
      letterSpacing: c.letterSpacing * scale,
      color: colorOverride ?? (c.useAccent ? accent : Colors.black87),
      fontWeight: FontWeight.w600,
    ),
  );
}
