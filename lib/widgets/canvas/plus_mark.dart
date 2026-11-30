import 'package:flutter/material.dart';

/// Painted "+" for an empty slot, arm length [size], bar thickness 20%
/// of the arm. A text glyph can't be sized reliably here (its ink box is
/// ~half the font size, so the plus came out tiny); a painted cross
/// matches the original app's plus exactly at any slot size.
class PlusMark extends StatelessWidget {
  final double size;
  final Color color;

  const PlusMark({super.key, required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _PlusPainter(color)),
    );
  }
}

class _PlusPainter extends CustomPainter {
  final Color color;

  _PlusPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    // Bar thickness ~0.12 x the arm: the original draws a text '+',
    // whose strokes are thin (measured ~4-5px on a 39px plus);
    // 0.2 x looked like a fat marker cross next to it.
    final t = size.shortestSide * 0.12;
    final paint = Paint()..color = color;
    final c = size.center(Offset.zero);
    canvas.drawRect(
        Rect.fromCenter(center: c, width: size.width, height: t), paint);
    canvas.drawRect(
        Rect.fromCenter(center: c, width: t, height: size.height), paint);
  }

  @override
  bool shouldRepaint(covariant _PlusPainter old) => old.color != color;
}
