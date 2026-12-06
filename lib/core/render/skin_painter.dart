import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../catalogue/models.dart';
import '../image/image_loader.dart';

/// Skin dressing painter: background, procedural pattern, plate, window,
/// film frame. JSON sizes are fractions of the canvas shorter side.
/// Tile patterns need their webp decoded first — [SkinBackground] loads it
/// and repaints when ready.
class SkinPainter extends CustomPainter {
  final LayoutTemplate layout;
  final SkinDef skin;
  final double scale;
  final ui.Image? tileImage;

  /// "Latar" override: replaces the skin background when set.
  final Color? backgroundOverride;

  SkinPainter({
    required this.layout,
    required this.skin,
    required this.scale,
    this.tileImage,
    this.backgroundOverride,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final shortSide = min(layout.canvasW, layout.canvasH) * scale;
    final raw = skin.raw;
    // Skin legacy (`skins.json`: tanpa `bands`/`decor`) tidak menggambar
    // `plate` dan tidak menggambar bingkai film. Capture JemBooth: margin
    // kanvas 12 skin legacy hanya berisi background/pola/stiker (warna plate
    // muncul semata di pill tanggal), dan `film` tidak punya satu piksel
    // warna lubang (#E8E2D5). Skin tema (`bands`/`decor`) tetap memakai
    // keduanya.
    final legacy = raw['bands'] == null && raw['decor'] == null;
    // Hard clip: pattern strokes (rotated stripes) must never bleed
    // outside the canvas box (Play parity: viewport stays clean).
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final contentBox = Offset.zero & size;
    // `gradient` (21 themed skins) is a linear fill over the whole canvas;
    // "Latar" overrides replace it entirely, and a skin without the key
    // keeps the flat `background` (plain has neither).
    final gradient = raw['gradient'] as Map?;
    final bg = Paint();
    final stops = (gradient?['colors'] as List?)
        ?.map((c) => parseHex(c as String?))
        .toList(growable: false);
    if (backgroundOverride != null) {
      bg.color = backgroundOverride!;
    } else if (stops != null && stops.length > 1) {
      // Angle in degrees, clockwise from "top to bottom": direction is
      // (cos, sin) and the line is centred, half-length the projection of
      // the box on that direction — `_gradientShader` in the original app:
      //   cos/sin(angle) → begin = centre − u·d/2, end = centre + u·d/2,
      //   d = |cos|·w + |sin|·h
      // sin/cos swapped put angle 90 (20 skins) left→right; the captures
      // prove it vertical (top dark, bottom light on `starry_night`).
      final angle = ((gradient?['angle'] as num?)?.toDouble() ?? 0) * pi / 180;
      final ux = cos(angle);
      final uy = sin(angle);
      final half = (ux.abs() * size.width + uy.abs() * size.height) / 2;
      // `Gradient.linear` needs one stop per colour once there are more
      // than two; `y2k_baby` ships 5 colours with no `stops` key.
      bg.shader = ui.Gradient.linear(
        Offset(size.width / 2 - ux * half, size.height / 2 - uy * half),
        Offset(size.width / 2 + ux * half, size.height / 2 + uy * half),
        stops,
        stops.length == 2
            ? null
            : [
                for (var i = 0; i < stops.length; i++)
                  i / (stops.length - 1),
              ],
      );
    } else {
      bg.color = stops?.first ?? skin.background;
    }
    canvas.drawRect(contentBox, bg);

    final pattern = raw['pattern'] as Map?;
    if (pattern != null) {
      _paintPattern(canvas, size, shortSide, pattern);
    }
    final plate = raw['plate'] as Map?;
    if (plate != null && !legacy) {
      final pad = ((plate['padding'] as num?)?.toDouble() ?? 0) * shortSide;
      // Zero padding means no plate (full-bleed would hide the skin).
      if (pad >= 1.0) {
        final plateRect = Rect.fromLTWH(
          pad,
          pad,
          size.width - pad * 2,
          size.height - pad * 2,
        );
        final radius =
            ((plate['radius'] as num?)?.toDouble() ?? 0) *
            min(plateRect.width, plateRect.height);
        canvas.drawRRect(
          RRect.fromRectAndRadius(plateRect, Radius.circular(radius)),
          Paint()..color = parseHex(plate['color'] as String?),
        );
        final outline = parseHex(
          plate['outline'] as String?,
          Colors.transparent,
        );
        final outlineWidth =
            ((plate['outlineWidth'] as num?)?.toDouble() ?? 0) * shortSide;
        if (outlineWidth >= 0.5 && outline.a > 0) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(plateRect, Radius.circular(radius)),
            Paint()
              ..color = outline
              ..style = PaintingStyle.stroke
              ..strokeWidth = outlineWidth,
          );
        }
      }
    }
    // NOTE: no canvas-level window/rim stroke (Play parity): the original
    // draws no rim at the canvas edge; window styling lives on the
    // per-slot frames. Plate + film paths above are kept.
    if (!legacy && (raw['frame'] as String?) == 'film') {
      _paintFilmFrame(canvas, size, const Color(0xFFE8E2D5));
    }
    canvas.restore();
  }

  void _paintPattern(Canvas canvas, Size size, double shortSide, Map pattern) {
    final base = parseHex(pattern['color'] as String?, Colors.transparent);
    final opacity = ((pattern['opacity'] as num?)?.toDouble() ?? 1.0).clamp(
      0.0,
      1.0,
    );
    final color = base.withValues(alpha: base.a * opacity);
    final spacing =
        ((pattern['spacing'] as num?)?.toDouble() ?? 0.05) * shortSide;
    final psize = ((pattern['size'] as num?)?.toDouble() ?? 0.02) * shortSide;
    if (spacing <= 1) return;
    switch (pattern['kind'] as String?) {
      case 'dots':
        final paint = Paint()..color = color;
        for (var y = spacing / 2; y < size.height; y += spacing) {
          for (var x = spacing / 2; x < size.width; x += spacing) {
            canvas.drawCircle(Offset(x, y), max(psize / 2, 0.5), paint);
          }
        }
      case 'grid':
        final paint = Paint()
          ..color = color
          ..strokeWidth = max(psize, 1);
        for (var x = 0.0; x <= size.width; x += spacing) {
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
        }
        for (var y = 0.0; y <= size.height; y += spacing) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
        }
      case 'gingham':
        // Pita gingham selebar setengah perioda, bukan `size` (default 12
        // design): capture `friendsgiving` di app asli mengukur pita 33
        // design dengan perioda 68 design (spacing 0.11333 x 600), sedangkan
        // pita 12 design membuat latar terlihat hampir polos.
        final bandW = spacing / 2;
        final paint = Paint()..color = color;
        for (var x = 0.0; x < size.width; x += spacing) {
          canvas.drawRect(Rect.fromLTWH(x, 0, bandW, size.height), paint);
        }
        for (var y = 0.0; y < size.height; y += spacing) {
          canvas.drawRect(Rect.fromLTWH(0, y, size.width, bandW), paint);
        }
      case 'checker':
        final paint = Paint()..color = color;
        var row = 0;
        for (var y = 0.0; y < size.height; y += spacing, row++) {
          for (
            var x = (row.isEven ? 0.0 : spacing);
            x < size.width;
            x += spacing * 2
          ) {
            canvas.drawRect(Rect.fromLTWH(x, y, spacing, spacing), paint);
          }
        }
      case 'stripes':
        final angle = ((pattern['angle'] as num?)?.toDouble() ?? 35) * pi / 180;
        final paint = Paint()..color = color;
        final diag = size.width + size.height;
        canvas.save();
        canvas.translate(size.width / 2, size.height / 2);
        canvas.rotate(-angle);
        for (var x = -diag; x < diag; x += spacing) {
          canvas.drawRect(Rect.fromLTWH(x, -diag, psize, diag * 2), paint);
        }
        canvas.restore();
      case 'tile':
        final img = tileImage;
        final asset = pattern['asset'] as String?;
        if (img != null && asset != null) {
          final opacity = ((pattern['opacity'] as num?)?.toDouble() ?? 1.0)
              .clamp(0.0, 1.0);
          final paint = Paint()
            ..color = Colors.white.withValues(alpha: opacity)
            ..filterQuality = FilterQuality.medium;
          // Tile across the canvas; spacing scales the tile cell.
          final cell = max(spacing, 8.0);
          final tw = img.width.toDouble();
          final th = img.height.toDouble();
          final s = cell / max(tw, th);
          final dw = tw * s;
          final dh = th * s;
          for (var y = 0.0; y < size.height; y += dh) {
            for (var x = 0.0; x < size.width; x += dw) {
              canvas.drawImageRect(
                img,
                Rect.fromLTWH(0, 0, tw, th),
                Rect.fromLTWH(x, y, dw, dh),
                paint,
              );
            }
          }
        }
      default:
        break;
    }
  }

  /// Bingkai film (`frame: film`) = dua kolom perforasi di tepi kiri dan
  /// kanan, bukan pita atas/bawah. Diukur pada capture app asli
  /// (`ref_themes/film_roll/editor.png`, kanvas 146 px untuk 600 design):
  /// lubang 3 x 6.5 px di x 6..10 dan 135..139, perioda 13.5 px, warna
  /// `window.colors[0]` (#EDE3D1). Tidak ada lubang di tepi atas/bawah.
  void _paintFilmFrame(Canvas canvas, Size size, Color holeColor) {
    final win = skin.raw['window'] as Map?;
    final holes = ((win?['colors'] as List?)?.isNotEmpty ?? false)
        ? (win!['colors'] as List).first as String?
        : win?['color'] as String?;
    final color = parseHex(holes, holeColor);
    final paint = Paint()..color = color;
    final holeW = 20 * scale;
    final holeH = 27 * scale;
    final period = 55 * scale;
    final inset = 25 * scale;
    final radius = Radius.circular(holeH * 0.2);
    for (var y = 10 * scale; y < size.height; y += period) {
      for (final x in [inset, size.width - inset - holeW]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, holeW, holeH),
            radius,
          ),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant SkinPainter old) =>
      old.skin != skin ||
      old.layout != layout ||
      old.scale != scale ||
      old.tileImage != tileImage ||
      old.backgroundOverride != backgroundOverride;
}

/// Background layer that decodes the tile webp (if any) before painting.
class SkinBackground extends StatefulWidget {
  final LayoutTemplate layout;
  final SkinDef skin;
  final double scale;
  final Color? backgroundOverride;
  final AssetImageLoader? loader;

  const SkinBackground({
    super.key,
    required this.layout,
    required this.skin,
    required this.scale,
    this.backgroundOverride,
    this.loader,
  });

  @override
  State<SkinBackground> createState() => _SkinBackgroundState();
}

class _SkinBackgroundState extends State<SkinBackground> {
  static const _bundled = BundledImageLoader();
  ui.Image? _tile;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(SkinBackground old) {
    super.didUpdateWidget(old);
    if (old.skin != widget.skin || old.loader != widget.loader) {
      _tile = null;
      _load();
    }
  }

  Future<void> _load() async {
    final asset = (widget.skin.raw['pattern'] as Map?)?['asset'] as String?;
    if (asset == null) return;
    try {
      final img = await (widget.loader ?? _bundled).load(asset);
      if (img == null || !mounted) return;
      setState(() => _tile = img);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: SkinPainter(
        layout: widget.layout,
        skin: widget.skin,
        scale: widget.scale,
        tileImage: _tile,
        backgroundOverride: widget.backgroundOverride,
      ),
    );
  }
}
