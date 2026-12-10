import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'shape_paths.dart';

/// Stiker shape prosedural (heart, star, sparkle, flower, cloud, dot).
class ShapeSticker extends StatelessWidget {
  final String? shape;
  final Color color;

  const ShapeSticker({super.key, required this.shape, required this.color});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: ShapePainter(shape, color));
  }
}

class ShapePainter extends CustomPainter {
  final String? shape;
  final Color color;
  ShapePainter(this.shape, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final w = size.width;
    final h = size.height;
    switch (shape) {
      case 'heart':
        drawHeart(canvas, size, paint);
      case 'star':
        drawStar(canvas, size, paint, 5, 0.5);
      case 'sparkle':
        drawSparkle(canvas, size, paint);
      case 'flower':
        for (var i = 0; i < 5; i++) {
          final a = i * 2 * pi / 5 - pi / 2;
          canvas.drawCircle(
              Offset(w / 2 + cos(a) * w * 0.28,
                  h / 2 + sin(a) * h * 0.28),
              w * 0.18,
              paint);
        }
        canvas.drawCircle(Offset(w / 2, h / 2), w * 0.16, paint);
      case 'cloud':
        canvas.drawCircle(Offset(w * 0.32, h * 0.6), w * 0.2, paint);
        canvas.drawCircle(Offset(w * 0.55, h * 0.45), w * 0.26, paint);
        canvas.drawCircle(Offset(w * 0.76, h * 0.62), w * 0.17, paint);
        canvas.drawRect(
            Rect.fromLTWH(w * 0.14, h * 0.55, w * 0.72, h * 0.25), paint);
      default: // 'dot' and unknown
        canvas.drawCircle(Offset(w / 2, h / 2), w / 2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant ShapePainter old) =>
      old.shape != shape || old.color != color;
}
