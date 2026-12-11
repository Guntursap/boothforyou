import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'ribbon_geometry.dart';
import 'ring_art.dart';

/// Pita strip: 4 artwork asli mengalir turun dalam kurva S.
///
/// Strip di dekat [ribbonSlots] fokus dicat besar + warna penuh; sisanya
/// mengecil, meredup, dan abu-abu sampai [RibbonPhase.saturation] naik.
class RibbonPainter extends CustomPainter {
  final List<RingFace> faces;
  final List<ui.Image> art;
  final double progress;
  final double shift;
  final Color glow;

  const RibbonPainter({
    required this.faces,
    required this.art,
    required this.progress,
    required this.shift,
    required this.glow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (faces.isEmpty) return;
    final ph = ribbonPhase(progress);
    // Lebar strip fokus: sepertiga layar, portrait 1:3 seperti asetnya.
    final focusW = size.shortestSide * 0.40;

    final slots = ribbonSlots(
      n: faces.length,
      ph: ph,
      indexShift: shift,
    );
    // Yang kecil dicat dulu supaya strip fokus menutupi.
    final order = List<int>.generate(slots.length, (i) => i)
      ..sort((a, b) => slots[a].scale.compareTo(slots[b].scale));

    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    for (final i in order) {
      final slot = slots[i];
      final near = ((slot.scale - 0.30) / 0.42).clamp(0.0, 1.0);
      final w = focusW;
      final h = w * 3;
      canvas.save();
      canvas.translate(slot.x * size.width, slot.y * size.height);
      canvas.rotate(slot.rotation);
      canvas.scale(slot.scale);
      _drawStrip(
        canvas,
        Rect.fromCenter(center: Offset.zero, width: w, height: h),
        i,
        near,
        ph.saturation,
        slot.dim,
      );
      canvas.restore();
    }
    canvas.restore();

    if (ph.flash > 0) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = Colors.white.withValues(alpha: 0.55 * ph.flash),
      );
    }
  }

  void _drawStrip(
    Canvas canvas,
    Rect rect,
    int i,
    double near,
    double saturation,
    double dim,
  ) {
    final w = rect.width;
    final face = faces[i % faces.length];
    final haze = 0.42 + 0.58 * near;

    // Bayangan + bingkai putih tipis: kartu terbaca sebagai objek.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect.inflate(w * 0.035).shift(Offset(0, 4 + 8 * near)),
        Radius.circular(w * 0.05),
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.30 * near),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect.inflate(w * 0.035),
        Radius.circular(w * 0.05),
      ),
      Paint()
        ..color = Color.lerp(
          const Color(0xFF242424),
          const Color(0xFFFFFFFF),
          haze,
        )!,
    );

    final image = art.isEmpty ? null : art[face.art % art.length];
    canvas.save();
    canvas.clipRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(w * 0.03)),
    );
    if (image != null) {
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        rect,
        Paint()
          ..colorFilter = _haze(saturation, near)
          ..filterQuality = FilterQuality.medium,
      );
    } else {
      canvas.drawRect(
        rect,
        Paint()..color = Color.lerp(Colors.black, face.paper, haze)!,
      );
    }
    canvas.restore();

    // Kilau tepi atas.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect.inflate(w * 0.035).deflate(1),
        Radius.circular(w * 0.05),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.14 * near),
    );
  }

  /// Abu-abu + gelap sesuai fokus. [saturation] mengubah semuanya sekaligus.
  ColorFilter _haze(double saturation, double near) {
    final m = ribbonSaturationMatrix(saturation * (0.35 + 0.65 * near));
    final b = 0.52 + 0.48 * near;
    for (var i = 0; i < 20; i++) {
      if (i % 5 != 4) m[i] = m[i] * b;
    }
    return ColorFilter.matrix(m);
  }

  @override
  bool shouldRepaint(covariant RibbonPainter old) => true;
}
