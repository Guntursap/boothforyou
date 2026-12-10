import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// White-outline die-cut sticker: a blurred white silhouette of the image
/// alpha (plus a soft drop shadow) behind the sharp image.
class DieCutSticker extends StatelessWidget {
  final ui.Image image;
  final Widget child;

  const DieCutSticker({super.key, required this.image, required this.child});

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
                imageFilter: ui.ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                child: CustomPaint(
                  painter: SilhouettePainter(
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

class SilhouettePainter extends CustomPainter {
  final ui.Image image;
  final Color color;
  SilhouettePainter(this.image, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Offset.zero & size,
      Paint()
        ..colorFilter = ColorFilter.mode(color, BlendMode.srcIn)
        ..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(covariant SilhouettePainter old) =>
      old.image != image || old.color != color;
}
