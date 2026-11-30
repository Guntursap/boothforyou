import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../catalogue/models.dart';
import '../image/image_loader.dart';

/// Sticker overlay for the canvas, mirroring `sticker_layout.dart`.
/// Shape stickers paint synchronously; asset webps load once and cache.
/// Placement is deterministic per skin+template (seeded PRNG): corner
/// zones with jitter, capped by `max`, sized within min/max fractions.
class StickerLayer extends StatefulWidget {
  final LayoutTemplate layout;
  final SkinDef skin;
  final double scale;
  final AssetImageLoader? loader;

  const StickerLayer({
    super.key,
    required this.layout,
    required this.skin,
    required this.scale,
    this.loader,
  });

  @override
  State<StickerLayer> createState() => _StickerLayerState();
}

class _StickerLayerState extends State<StickerLayer> {
  static const _bundled = BundledImageLoader();
  Map<String, ui.Image> _assets = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(StickerLayer old) {
    super.didUpdateWidget(old);
    if (old.skin != widget.skin ||
        old.layout != widget.layout ||
        old.loader != widget.loader) {
      _assets = {};
      _load();
    }
  }

  Future<void> _load() async {
    final loader = widget.loader ?? _bundled;
    final stickers =
        widget.skin.raw['stickers'] as Map?;
    final items =
        (stickers?['items'] as List?) ?? const [];
    final decor = (widget.skin.raw['decor'] as List?) ?? const [];
    final paths = {
      for (final Map it in items)
        if (it['asset'] is String) it['asset'] as String,
      for (final m in decor)
        if (m is Map && m['asset'] is String) m['asset'] as String,
    };
    if (paths.isEmpty) {
      if (mounted) setState(() => _assets = {});
      return;
    }
    final loaded = <String, ui.Image>{};
    for (final p in paths) {
      try {
        final img = await loader.load(p);
        if (img == null) continue;
        loaded[p] = img;
      } catch (_) {
        // Asset hilang/rusak: lewati sticker ini.
      }
    }
    if (mounted) setState(() => _assets = loaded);
  }

  @override
  Widget build(BuildContext context) {
    final stickers =
        widget.skin.raw['stickers'] as Map?;
    final items =
        (stickers?['items'] as List?) ?? const [];
    final decor =
        (widget.skin.raw['decor'] as List?) ?? const [];
    if (items.isEmpty && decor.isEmpty) {
      return const SizedBox.shrink();
    }
    final s = widget.scale;
    final w = widget.layout.canvasW * s;
    final h = widget.layout.canvasH * s;
    final shortSide =
        min(widget.layout.canvasW, widget.layout.canvasH) * s;
    final placed = stickers == null
        ? const <_Placed>[]
        : _place(items, stickers, w, h, shortSide);
    // Bands design-space mapping (Play parity): with `bands`, decor
    // positions are band-local in design space (header at (0,0), body
    // below header, footer at the bottom); design space maps
    // non-uniformly onto the canvas.
    final bands = widget.skin.raw['bands'] as Map?;
    double dxx = 1.0, dyy = 1.0, designH = 0.0;
    if (bands != null) {
      final dw = (bands['designWidth'] as num?)?.toDouble() ??
          widget.layout.canvasW;
      designH = (bands['designHeight'] as num?)?.toDouble() ??
          widget.layout.canvasH;
      if (dw > 0) dxx = widget.layout.canvasW / dw;
      if (designH > 0) dyy = widget.layout.canvasH / designH;
    }
    return SizedBox(
      width: w,
      height: h,
      child: Stack(
        children: [
          // Theme dressing (headers, footers, characters), band-local.
          // Items are either `asset` webp images (optionally wrapped in a
          // die-cut halo via `"diecut": true`) or procedural `shape`s.
          for (final m in decor)
            if (m is Map)
              Builder(builder: (context) {
                // Anchor point in canvas px. Sizes stay natural (design
                // px): items never squish. Header pins to the top,
                // footer pins to the bottom, body bridges between —
                // this mirrors the original app on every layout.
                final band = m['band'] as String?;
                final headerB =
                    (bands?['header'] as num?)?.toDouble() ?? 0;
                final footerB =
                    (bands?['footer'] as num?)?.toDouble() ?? 0;
                var ww = (m['width'] as num).toDouble() * s;
                var hh = (m['height'] as num).toDouble() * s;
                final ax = (m['x'] as num).toDouble() * dxx * s;
                double ay;
                if (bands == null) {
                  ay = (m['y'] as num).toDouble() * s;
                } else if (band == 'footer') {
                  final yAbs = (m['y'] as num).toDouble() +
                      designH -
                      footerB;
                  ay = (widget.layout.canvasH - (designH - yAbs)) * s;
                } else if (band == 'body') {
                  // Body decor maps through the body band, not by dyy
                  // from the header: measured on the original app over
                  // 10 layouts, ay = 0.09 * canvasH + 0.75 * dyy *
                  // (y + headerB) lands the pie and the maple within
                  // ~6 design px everywhere (Story: pie 707 vs 707,
                  // maple 1090 vs 1090 in the original; Grid, Polaroid
                  // and Duo match too). The old headerB + y * dyy left
                  // the maple ~120-150 px too low and the pie ~50-90 px
                  // too high. The one outlier is strip_classic_3 (the
                  // authored-slots layout), off ~30 px either way.
                  final yAbs =
                      (m['y'] as num).toDouble() + headerB;
                  ay = (0.09 * widget.layout.canvasH +
                          0.75 * dyy * yAbs) *
                      s;
                } else {
                  ay = (m['y'] as num).toDouble() * s;
                }
                // Responsive sizing for large header/footer art, measured
                // against the original app over all 100 Thanksgiving
                // layouts: the original does NOT draw decor at authored
                // size. The turkey is min(0.26 * canvasH, 0.46 *
                // canvasW) wide with its bottom edge at 0.90 * canvasH
                // (0.25 / 0.445 measured ~4% small on every layout).
                // The title is drawn at its natural design-mapped width
                // (authored width * dxx) with the aspect ratio kept,
                // capped only so its height stays within ~0.19 * canvasH
                // (the 0.365 * H width cap measured earlier is that
                // height cap expressed as a width; applying it as a
                // width cap on tall canvases shrank the title and, with
                // the old dyy height, flattened it). Its centre-y is the
                // authored y mapped by the mean of dxx and dyy (see
                // below). Small sparkles keep authored size (no data
                // they differ).
                final authoredW = (m['width'] as num).toDouble();
                if (authoredW >= 100) {
                  if (band == 'header') {
                    final authoredH = (m['height'] as num).toDouble();
                    final naturalW = authoredW * dxx * s;
                    // Cap the height at ~0.19 * canvasH; the width
                    // follows from the aspect ratio.
                    final maxH = 0.19 * h;
                    final naturalH = naturalW * (authoredH / authoredW);
                    ww = naturalH > maxH
                        ? maxH * (authoredW / authoredH)
                        : naturalW;
                    hh = ww * (authoredH / authoredW);
                    // Centre-y is mapped by a power of the two design
                    // scales, dxx^0.75 * dyy^0.7, not by dyy alone and
                    // not by their mean: dyy alone leaves the title
                    // ~45 design px too high on a tall canvas (Story,
                    // dxx 1.8 / dyy 1.07) and the mean still leaves the
                    // orange word ~26 px too high (cy 199 vs 225 in the
                    // original), while the power lands Story within 2 px
                    // and keeps Classic exact (dxx = dyy = 1) and Grid
                    // within ~6 px. Measured on the original app.
                    ay = (m['y'] as num).toDouble() *
                        pow(dxx, 0.75) *
                        pow(dyy, 0.7) *
                        s;
                  } else if (band == 'footer') {
                    final targetW =
                        min(0.26 * h, 0.46 * w);
                    final k = targetW / ww;
                    ww = targetW;
                    hh *= k;
                    ay = 0.90 * h - hh / 2;
                  }
                }
                var left = ax;
                var top = ay - hh / 2;
                switch (m['anchor'] as String?) {
                  case 'left':
                    break;
                  case 'right':
                    left -= ww;
                  default:
                    left -= ww / 2;
                }
                final shape = m['shape'] as String?;
                final asset = m['asset'] as String?;
                final img =
                    asset != null ? _assets[asset] : null;
                if (shape == null && img == null) {
                  return const SizedBox.shrink();
                }
                final color = parseHex(
                    m['color'] as String?, Colors.white);
                Widget art = shape != null
                    ? _ShapeSticker(shape: shape, color: color)
                    : _AssetSticker(image: img!);
                if (m['diecut'] == true && img != null) {
                  art = _DieCut(image: img, child: art);
                }
                return Positioned(
                  left: left,
                  top: top,
                  width: ww,
                  height: hh,
                  child: art,
                );
              }),
          for (final p in placed)
            if (p.asset == null)
              Positioned(
                left: p.rect.left,
                top: p.rect.top,
                width: p.rect.width,
                height: p.rect.height,
                child: Transform.rotate(
                  angle: p.rotation,
                  child: _ShapeSticker(
                    shape: p.shape,
                    color: p.color,
                  ),
                ),
              ),
          // Asset stickers paint from decoded images (no re-decode).
          for (final p in placed)
            if (p.asset != null && _assets[p.asset] != null)
              Positioned(
                left: p.rect.left,
                top: p.rect.top,
                width: p.rect.width,
                height: p.rect.height,
                child: Transform.rotate(
                  angle: p.rotation,
                  child: _AssetSticker(image: _assets[p.asset]!),
                ),
              ),
        ],
      ),
    );
  }

  List<_Placed> _place(
      List items, Map stickers, double w, double h, double shortSide) {
    final seed = widget.skin.id.hashCode ^ widget.layout.id.hashCode;
    final rnd = Random(seed);
    final max = ((stickers['max'] as num?)?.toInt() ?? 8);
    final density =
        ((stickers['density'] as num?)?.toDouble() ?? 1.0);
    final minSize =
        ((stickers['minSize'] as num?)?.toDouble() ?? 0.08);
    final maxSize =
        ((stickers['maxSize'] as num?)?.toDouble() ?? 0.16);
    final rotMax =
        (((stickers['rotation'] as num?)?.toDouble() ?? 14) *
                pi /
                180);
    final count = min(max, 4 + (density * 3).round());
    // Corner-biased anchor zones keep the strip center readable.
    const zones = [
      [0.06, 0.04],
      [0.86, 0.04],
      [0.06, 0.88],
      [0.86, 0.88],
      [0.46, 0.02],
      [0.46, 0.93],
      [0.02, 0.46],
      [0.9, 0.46],
    ];
    final out = <_Placed>[];
    for (var i = 0; i < count; i++) {
      final item = items[rnd.nextInt(items.length)] as Map;
      final size = (minSize +
              rnd.nextDouble() * (maxSize - minSize)) *
          shortSide;
      final zone = zones[i % zones.length];
      final cx = (zone[0] + (rnd.nextDouble() - 0.5) * 0.1) * w;
      final cy = (zone[1] + (rnd.nextDouble() - 0.5) * 0.1) * h;
      final color = parseHex(
          item['color'] as String?, Colors.white);
      out.add(_Placed(
        rect: Rect.fromCenter(
            center: Offset(cx, cy), width: size, height: size),
        rotation: (rnd.nextDouble() * 2 - 1) * rotMax,
        shape: item['shape'] as String?,
        asset: item['asset'] as String?,
        color: color,
      ));
    }
    return out;
  }
}

class _Placed {
  final Rect rect;
  final double rotation;
  final String? shape;
  final String? asset;
  final Color color;

  _Placed({
    required this.rect,
    required this.rotation,
    required this.shape,
    required this.asset,
    required this.color,
  });
}

class _AssetSticker extends StatelessWidget {
  final ui.Image image;
  const _AssetSticker({required this.image});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _ImagePainter(image));
  }
}

class _ImagePainter extends CustomPainter {
  final ui.Image image;
  _ImagePainter(this.image);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(),
          image.height.toDouble()),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(covariant _ImagePainter old) =>
      old.image != image;
}
/// White-outline die-cut sticker: a blurred white silhouette of the image
/// alpha (plus a soft drop shadow) behind the sharp image.
class _DieCut extends StatelessWidget {
  final ui.Image image;
  final Widget child;
  const _DieCut({required this.image, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: Transform.translate(
            offset: const Offset(0, 2),
            child: Transform.scale(
              // Subtle drop shadow only. The white die-cut halo is
              // gone: the original app's stickers have the artwork's
              // own thin dark outline, not a white glow — the halo
              // (even at 1.04 + blur 2) read as a "cahaya" (light)
              // around the turkey, maple and pie.
              scale: 1.02,
              child: ImageFiltered(
                imageFilter:
                    ui.ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                child: CustomPaint(
                  painter: _SilhouettePainter(
                      image, Colors.black.withValues(alpha: 0.20)),
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(child: child),
      ],
    );
  }
}

class _SilhouettePainter extends CustomPainter {
  final ui.Image image;
  final Color color;
  _SilhouettePainter(this.image, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(),
          image.height.toDouble()),
      Offset.zero & size,
      Paint()
        ..colorFilter = ColorFilter.mode(color, BlendMode.srcIn)
        ..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(covariant _SilhouettePainter old) =>
      old.image != image || old.color != color;
}

class _ShapeSticker extends StatelessWidget {
  final String? shape;
  final Color color;
  const _ShapeSticker({required this.shape, required this.color});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _ShapePainter(shape, color));
  }
}

class _ShapePainter extends CustomPainter {
  final String? shape;
  final Color color;
  _ShapePainter(this.shape, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final w = size.width;
    final h = size.height;
    switch (shape) {
      case 'heart':
        _heart(canvas, size, paint);
      case 'star':
        _star(canvas, size, paint, 5, 0.5);
      case 'sparkle':
        _sparkle(canvas, size, paint);
      case 'flower':
        for (var i = 0; i < 5; i++) {
          final a = i * 2 * pi / 5 - pi / 2;
          canvas.drawCircle(
              Offset(w / 2 + cos(a) * w * 0.28,
                  h / 2 + sin(a) * h * 0.28),
              w * 0.18,
              paint);
        }
        canvas.drawCircle(
            Offset(w / 2, h / 2), w * 0.16, paint);
      case 'cloud':
        canvas.drawCircle(
            Offset(w * 0.32, h * 0.6), w * 0.2, paint);
        canvas.drawCircle(
            Offset(w * 0.55, h * 0.45), w * 0.26, paint);
        canvas.drawCircle(
            Offset(w * 0.76, h * 0.62), w * 0.17, paint);
        canvas.drawRect(
            Rect.fromLTWH(w * 0.14, h * 0.55, w * 0.72, h * 0.25),
            paint);
      default: // 'dot' and unknown
        canvas.drawCircle(
            Offset(w / 2, h / 2), w / 2, paint);
    }
  }

  void _heart(Canvas canvas, Size size, Paint paint) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.5, h * 0.92)
      ..cubicTo(w * -0.1, h * 0.55, w * 0.32, h * -0.08, w * 0.5,
          h * 0.32)
      ..cubicTo(w * 0.68, h * -0.08, w * 1.1, h * 0.55, w * 0.5,
          h * 0.92)
      ..close();
    canvas.drawPath(path, paint);
  }

  void _star(Canvas canvas, Size size, Paint paint, int points,
      double inner) {
    final w = size.width;
    final h = size.height;
    final path = Path();
    for (var i = 0; i < points * 2; i++) {
      final r = (i.isEven ? 0.5 : 0.5 * inner) * w;
      final a = i * pi / points - pi / 2;
      final p = Offset(
          w / 2 + cos(a) * r, h / 2 + sin(a) * r);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  void _sparkle(Canvas canvas, Size size, Paint paint) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.5, 0)
      ..quadraticBezierTo(
          w * 0.56, h * 0.44, w, h * 0.5)
      ..quadraticBezierTo(
          w * 0.56, h * 0.56, w * 0.5, h)
      ..quadraticBezierTo(
          w * 0.44, h * 0.56, 0, h * 0.5)
      ..quadraticBezierTo(
          w * 0.44, h * 0.44, w * 0.5, 0)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ShapePainter old) =>
      old.shape != shape || old.color != color;
}
