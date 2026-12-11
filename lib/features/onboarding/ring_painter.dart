import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../core/catalogue/models.dart';
import 'ring_geometry.dart';

/// Helix/tunnel/flat-ring 3D: satu painter, transform 4x4, depth sort.
///
/// Wajah kartu = artwork strip asli (`assets/templates/strips`). Kalau
/// artwork belum termuat, kartu digambar dari data template (kertas +
/// slot berwarna) supaya ring tidak pernah kosong.
class RingPainter extends CustomPainter {
  final List<LayoutTemplate> templates;
  final List<ui.Image> art;
  final double progress;
  final double yaw;
  final Color glow;
  final Color accent;

  const RingPainter({
    required this.templates,
    required this.art,
    required this.progress,
    required this.yaw,
    required this.glow,
    required this.accent,
  });

  static const _photos = <Color>[
    Color(0xFFF0A35E),
    Color(0xFFE2704A),
    Color(0xFF6FA8A0),
    Color(0xFFCBA86B),
    Color(0xFF9B7BC4),
    Color(0xFFD98C8C),
    Color(0xFF7FA8D8),
    Color(0xFFC9C06B),
  ];

  /// Haze kedalaman: kartu jauh lebih gelap dan kurang jenuh.
  ColorFilter _haze(double saturation, double near) {
    final m = ringSaturationMatrix(saturation * (0.45 + 0.55 * near));
    final b = 0.42 + 0.58 * near;
    for (var i = 0; i < 20; i++) {
      if (i % 5 != 4) m[i] = m[i] * b;
    }
    return ColorFilter.matrix(m);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (templates.isEmpty) return;
    final n = templates.length;
    // Radius > setengah layar: ring melebar keluar tepi, seperti rujukan.
    final r = size.shortestSide * 0.62;
    // Rasio 1:3 = kanvas strip asli (600×1800), jadi artwork tidak dipotong.
    final cardW = size.shortestSide * 0.13;
    final cardSize = Size(cardW, cardW * 3);
    final ph = ringPhase(progress.clamp(0.0, 1.0), size, r);
    final camera = ringCamera(
      tilt: ph.tilt,
      cameraZ: ph.cameraZ,
      lift: ph.lift,
    );

    final mats = <Matrix4>[];
    for (var i = 0; i < n; i++) {
      mats.add(
        ringCardMatrix(
          angle: i * 2 * math.pi / n + yaw + ph.helixMix * progress * 6 * math.pi,
          y: ph.helixMix * (i - (n - 1) / 2) * cardSize.height * 0.09,
          radius: ph.radius,
        ),
      );
    }
    // z lebih besar = lebih jauh (perspektif `setEntry(3,2,0.0016)`), jadi
    // kartu jauh dicat lebih dulu.
    final depths = [for (var i = 0; i < n; i++) ringDepth(camera, mats[i])];
    final order = List<int>.generate(n, (i) => i)
      ..sort((a, b) => depths[b].compareTo(depths[a]));
    final dMin = depths.reduce(math.min);
    final dMax = depths.reduce(math.max);
    final span = (dMax - dMin).abs() < 1e-6 ? 1.0 : dMax - dMin;

    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: cardSize.width,
      height: cardSize.height,
    );
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(1 - 0.10 * ph.helixMix);
    for (final i in order) {
      final near = ((dMax - depths[i]) / span).clamp(0.0, 1.0);
      canvas.save();
      canvas.transform(camera.multiplied(mats[i]).storage);
      _drawCard(canvas, rect, i, near, ph.saturation);
      canvas.restore();
    }
    canvas.restore();

    if (ph.tilt > 0.55) {
      final alpha = ((ph.tilt - 0.55) / 0.6).clamp(0.0, 1.0) * 0.35;
      final paint = Paint()
        ..color = glow.withValues(alpha: alpha)
        ..strokeWidth = 1.5;
      final c = size.center(Offset.zero);
      for (var i = 0; i < 24; i++) {
        final a = i * math.pi / 12;
        canvas.drawLine(
          c,
          c + Offset(math.cos(a), math.sin(a)) * size.longestSide,
          paint,
        );
      }
    }

    if (ph.flash > 0) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = glow.withValues(alpha: 0.55 * ph.flash),
      );
    }
  }

  void _drawCard(Canvas canvas, Rect rect, int i, double near, double sat) {
    final w = rect.width;
    final haze = 0.35 + 0.65 * near;
    final frame = RRect.fromRectAndRadius(
      rect.inflate(w * 0.06),
      Radius.circular(w * 0.12),
    );
    // Bayangan jatuh: makin dekat makin tebal.
    canvas.drawRRect(
      frame.shift(Offset(0, 5 + 9 * near)),
      Paint()
        ..color = const Color(0xFF000000).withValues(alpha: 0.32 * near),
    );
    // Bingkai putih ala polaroid.
    canvas.drawRRect(
      frame,
      Paint()
        ..color = Color.lerp(
          const Color(0xFF2A2A2A),
          const Color(0xFFFFFFFF),
          haze,
        )!,
    );
    final image = art.isEmpty ? null : art[i % art.length];
    if (image != null) {
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        rect,
        Paint()
          ..colorFilter = _haze(sat, near)
          ..filterQuality = FilterQuality.medium,
      );
    } else {
      _drawFallback(canvas, rect, templates[i], i, near);
    }
    // Kilau tepi: kartu terbaca sebagai objek, bukan bidang datar.
    canvas.drawRRect(
      frame.deflate(1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.16 * near),
    );
  }

  /// Kartu data-only: dipakai hanya saat artwork belum termuat.
  void _drawFallback(
    Canvas canvas,
    Rect rect,
    LayoutTemplate t,
    int index,
    double near,
  ) {
    final w = rect.width;
    final haze = 0.35 + 0.65 * near;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(w * 0.08)),
      Paint()
        ..color = Color.lerp(
          const Color(0xFF0C0C0C),
          parseHex(t.background),
          haze,
        )!,
    );
    final s = rect.width / t.canvasW;
    for (var j = 0; j < t.slots.length; j++) {
      final slot = t.slots[j];
      final base = HSVColor.fromColor(_photos[index % _photos.length]);
      final c = base
          .withHue((base.hue + j * 26) % 360)
          .withSaturation(0.5)
          .withValue(0.85)
          .toColor();
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            rect.left + slot.x * s,
            rect.top + slot.y * s,
            slot.w * s,
            slot.h * s,
          ),
          slot.displayRadius(s),
        ),
        Paint()..color = Color.lerp(const Color(0xFF141414), c, haze)!,
      );
    }
  }

  @override
  bool shouldRepaint(covariant RingPainter old) => true;
}
