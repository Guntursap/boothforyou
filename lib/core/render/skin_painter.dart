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
    final shortSide =
        min(layout.canvasW, layout.canvasH) * scale;
    final raw = skin.raw;
    canvas.drawRect(
        Offset.zero & size,
        Paint()..color = backgroundOverride ?? skin.background);

    final pattern = raw['pattern'] as Map?;
    if (pattern != null) {
      _paintPattern(canvas, size, shortSide, pattern);
    }

    final plate = raw['plate'] as Map?;
    Rect content = Offset.zero & size;
    if (plate != null) {
      final pad =
          ((plate['padding'] as num?)?.toDouble() ?? 0) * shortSide;
      // Zero padding means no plate (full-bleed would hide the skin).
      if (pad >= 1.0) {
        content = Rect.fromLTWH(
            pad, pad, size.width - pad * 2, size.height - pad * 2);
        final radius = ((plate['radius'] as num?)?.toDouble() ?? 0) *
            min(content.width, content.height);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              content, Radius.circular(radius)),
          Paint()..color = parseHex(plate['color'] as String?),
        );
        final outline = parseHex(plate['outline'] as String?, Colors.transparent);
        final outlineWidth =
            ((plate['outlineWidth'] as num?)?.toDouble() ?? 0) *
                shortSide;
        if (outlineWidth >= 0.5 && outline.a > 0) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
                content, Radius.circular(radius)),
            Paint()
              ..color = outline
              ..style = PaintingStyle.stroke
              ..strokeWidth = outlineWidth,
          );
        }
      }
    }

    final window = raw['window'] as Map?;
    if (window != null) {
      final w =
          ((window['width'] as num?)?.toDouble() ?? 0) * shortSide;
      if (w > 0.5) {
        final inset = content;
        final winColors = window['colors'] as List?;
        final windowColor = winColors != null && winColors.isNotEmpty
            ? parseHex(winColors.first as String?,
                const Color(0xFFFFFFFF))
            : parseHex(window['color'] as String?);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              inset, Radius.circular(w)),
          Paint()
            ..color = windowColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = w,
        );
        final rimColor =
            parseHex(window['rimColor'] as String?, Colors.transparent);
        final rimWidth =
            ((window['rimWidth'] as num?)?.toDouble() ?? 0) *
                shortSide;
        if (rimWidth >= 0.5 && rimColor.a > 0) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
                inset, Radius.circular(w + rimWidth)),
            Paint()
              ..color = rimColor
              ..style = PaintingStyle.stroke
              ..strokeWidth = rimWidth,
          );
        }
      }
    }

    if ((raw['frame'] as String?) == 'film') {
      _paintFilmFrame(canvas, size);
    }
  }

  void _paintPattern(
      Canvas canvas, Size size, double shortSide, Map pattern) {
    final base =
        parseHex(pattern['color'] as String?, Colors.transparent);
    final opacity =
        ((pattern['opacity'] as num?)?.toDouble() ?? 1.0).clamp(0.0, 1.0);
    final color = base.withValues(alpha: base.a * opacity);
    final spacing =
        ((pattern['spacing'] as num?)?.toDouble() ?? 0.05) * shortSide;
    final psize =
        ((pattern['size'] as num?)?.toDouble() ?? 0.02) * shortSide;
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
        final paint = Paint()..color = color;
        for (var x = 0.0; x < size.width; x += spacing) {
          canvas.drawRect(
              Rect.fromLTWH(x, 0, psize, size.height), paint);
        }
        for (var y = 0.0; y < size.height; y += spacing) {
          canvas.drawRect(
              Rect.fromLTWH(0, y, size.width, psize), paint);
        }
      case 'checker':
        final paint = Paint()..color = color;
        var row = 0;
        for (var y = 0.0; y < size.height; y += spacing, row++) {
          for (var x = (row.isEven ? 0.0 : spacing);
              x < size.width;
              x += spacing * 2) {
            canvas.drawRect(
                Rect.fromLTWH(x, y, spacing, spacing), paint);
          }
        }
      case 'stripes':
        final angle =
            ((pattern['angle'] as num?)?.toDouble() ?? 35) *
                pi /
                180;
        final paint = Paint()..color = color;
        final diag = size.width + size.height;
        canvas.save();
        canvas.translate(size.width / 2, size.height / 2);
        canvas.rotate(-angle);
        for (var x = -diag; x < diag; x += spacing) {
          canvas.drawRect(
              Rect.fromLTWH(x, -diag, psize, diag * 2), paint);
        }
        canvas.restore();
      case 'tile':
        final img = tileImage;
        final asset = pattern['asset'] as String?;
        if (img != null && asset != null) {
          final opacity =
              ((pattern['opacity'] as num?)?.toDouble() ?? 1.0)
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
                  paint);
            }
          }
        }
      default:
        break;
    }
  }

  void _paintFilmFrame(Canvas canvas, Size size) {
    const bandFrac = 0.085;
    final bandH = size.height * bandFrac;
    final band = Paint()..color = Colors.black.withValues(alpha: 0.85);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, bandH), band);
    canvas.drawRect(
        Rect.fromLTWH(
            0, size.height - bandH, size.width, bandH),
        band);
    final holeW = bandH * 0.55;
    final holeH = bandH * 0.42;
    final hole = Paint()..color = const Color(0xFFE8E2D5);
    var i = 0;
    for (var x = holeW * 0.5;
        x < size.width;
        x += holeW * 1.9, i++) {
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, (bandH - holeH) / 2, holeW, holeH),
        Radius.circular(holeH * 0.2),
      );
      canvas.drawRRect(r, hole);
      canvas.drawRRect(
          r.shift(Offset(0, size.height - bandH)), hole);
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
    final asset =
        (widget.skin.raw['pattern'] as Map?)?['asset'] as String?;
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
