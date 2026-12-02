import 'dart:math';
import 'dart:ui';

/// Path shape prosedural yang dipakai [ShapePainter].
void drawHeart(Canvas canvas, Size size, Paint paint) {
  final w = size.width;
  final h = size.height;
  final path = Path()
    ..moveTo(w * 0.5, h * 0.92)
    ..cubicTo(w * -0.1, h * 0.55, w * 0.32, h * -0.08, w * 0.5, h * 0.32)
    ..cubicTo(w * 0.68, h * -0.08, w * 1.1, h * 0.55, w * 0.5, h * 0.92)
    ..close();
  canvas.drawPath(path, paint);
}

void drawStar(
    Canvas canvas, Size size, Paint paint, int points, double inner) {
  final w = size.width;
  final h = size.height;
  final path = Path();
  for (var i = 0; i < points * 2; i++) {
    final r = (i.isEven ? 0.5 : 0.5 * inner) * w;
    final a = i * pi / points - pi / 2;
    final p = Offset(w / 2 + cos(a) * r, h / 2 + sin(a) * r);
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  path.close();
  canvas.drawPath(path, paint);
}

void drawSparkle(Canvas canvas, Size size, Paint paint) {
  final w = size.width;
  final h = size.height;
  final path = Path()
    ..moveTo(w * 0.5, 0)
    ..quadraticBezierTo(w * 0.56, h * 0.44, w, h * 0.5)
    ..quadraticBezierTo(w * 0.56, h * 0.56, w * 0.5, h)
    ..quadraticBezierTo(w * 0.44, h * 0.56, 0, h * 0.5)
    ..quadraticBezierTo(w * 0.44, h * 0.44, w * 0.5, 0)
    ..close();
  canvas.drawPath(path, paint);
}
