import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// Stiker dari gambar terdekode (tanpa decode ulang per frame).
class ImageSticker extends StatelessWidget {
  final ui.Image image;

  const ImageSticker({super.key, required this.image});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: ImagePainter(image));
  }
}

class ImagePainter extends CustomPainter {
  final ui.Image image;
  ImagePainter(this.image);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(covariant ImagePainter old) => old.image != image;
}
