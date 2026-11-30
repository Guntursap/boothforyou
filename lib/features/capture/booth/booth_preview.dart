import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

/// Preview full-bleed yang menutup seluruh layar (cover).
class BoothPreview extends StatelessWidget {
  final CameraController controller;

  const BoothPreview({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final size = controller.value.previewSize!;
    return FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: size.width,
        height: size.height,
        child: CameraPreview(controller),
      ),
    );
  }
}
