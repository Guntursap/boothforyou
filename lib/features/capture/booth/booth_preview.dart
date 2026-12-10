import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

/// Preview full-bleed yang menutup seluruh layar (cover). `previewSize`
/// datang dalam orientasi sensor (landscape di Android), jadi w/h ditukar
/// saat layar portrait supaya gambar tidak gepeng.
class BoothPreview extends StatelessWidget {
  final CameraController controller;

  const BoothPreview({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final raw = controller.value.previewSize!;
    final portrait = MediaQuery.orientationOf(context) == Orientation.portrait;
    final size = portrait
        ? Size(raw.height, raw.width)
        : Size(raw.width, raw.height);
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
