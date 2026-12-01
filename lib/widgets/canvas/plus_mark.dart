import 'package:flutter/material.dart';

/// Painted "+" for an empty slot: arm length [size], bar thickness [bar]
/// as a fraction of the arm (0.078 themed, 0.18 plain — both measured on
/// the original app). A text glyph can't be sized reliably here (its ink
/// box is ~half the font size), so the cross is painted.
class PlusMark extends StatelessWidget {
  final double size;
  final Color color;
  final double bar;

  const PlusMark({
    super.key,
    required this.size,
    required this.color,
    this.bar = 0.078,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _PlusPainter(color, bar)),
    );
  }
}

class _PlusPainter extends CustomPainter {
  final Color color;
  final double bar;

  _PlusPainter(this.color, this.bar);

  @override
  void paint(Canvas canvas, Size size) {
    final t = size.shortestSide * bar;
    final paint = Paint()..color = color;
    final c = size.center(Offset.zero);
    canvas.drawRect(
        Rect.fromCenter(center: c, width: size.width, height: t), paint);
    canvas.drawRect(
        Rect.fromCenter(center: c, width: t, height: size.height), paint);
  }

  @override
  bool shouldRepaint(covariant _PlusPainter old) =>
      old.color != color || old.bar != bar;
}
