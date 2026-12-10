import 'package:material_ui/material_ui.dart';

/// Painted "+" for an empty slot: length [size], bar thickness [bar]
/// as a fraction of the length (0.078 themed, 0.09 plain — both measured
/// on the original app). A text glyph can't be sized reliably here (its
/// ink box is ~half the font size), so the cross is painted.
///
/// [rounded] draws the plain skin's round-capped bars (the original uses
/// rounded ends there) and [core] paints the darker overlap square the
/// two semi-transparent strokes leave at their crossing.
class PlusMark extends StatelessWidget {
  final double size;
  final Color color;
  final double bar;
  final bool rounded;
  final Color? core;

  const PlusMark({
    super.key,
    required this.size,
    required this.color,
    this.bar = 0.078,
    this.rounded = false,
    this.core,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _PlusPainter(color, bar, rounded, core)),
    );
  }
}

class _PlusPainter extends CustomPainter {
  final Color color;
  final double bar;
  final bool rounded;
  final Color? core;

  _PlusPainter(this.color, this.bar, this.rounded, this.core);

  @override
  void paint(Canvas canvas, Size size) {
    final t = size.shortestSide * bar;
    final paint = Paint()..color = color;
    final c = size.center(Offset.zero);
    if (rounded) {
      // Round caps grow past the endpoints by t/2; inset so the painted
      // length stays [size] like the measured original.
      final stroke = Paint()
        ..color = color
        ..strokeWidth = t
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(t / 2, c.dy),
          Offset(size.width - t / 2, c.dy), stroke);
      canvas.drawLine(Offset(c.dx, t / 2),
          Offset(c.dx, size.height - t / 2), stroke);
    } else {
      canvas.drawRect(
          Rect.fromCenter(center: c, width: size.width, height: t), paint);
      canvas.drawRect(
          Rect.fromCenter(center: c, width: t, height: size.height), paint);
    }
    if (core != null) {
      canvas.drawRect(
          Rect.fromCenter(center: c, width: t, height: t),
          Paint()..color = core!);
    }
  }

  @override
  bool shouldRepaint(covariant _PlusPainter old) =>
      old.color != color ||
      old.bar != bar ||
      old.rounded != rounded ||
      old.core != core;
}
