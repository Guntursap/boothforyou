import 'package:flutter/material.dart';

import '../../../../core/catalogue/models.dart';
import '../../../../widgets/template_canvas.dart';

/// Contain-fit full [TemplateCanvas] (empty slots) of [layout] dressed in
/// [skin] — same dressed render as the original bingkai carousel.
class SkinThumbMini extends StatelessWidget {
  final LayoutTemplate layout;
  final SkinDef skin;
  final double w;
  final double h;
  final String captionText;
  final Color? captionColor;
  final String catalogBase;

  const SkinThumbMini({
    super.key,
    required this.layout,
    required this.skin,
    this.w = 76.0,
    this.h = 104.0,
    this.captionText = '',
    this.captionColor,
    this.catalogBase = '',
  });

  @override
  Widget build(BuildContext context) {
    // Design-space canvas, then FittedBox contain into (w, h) so aspect
    // matches the main editor canvas (Play parity).
    return SizedBox(
      width: w,
      height: h,
      child: Center(
        child: FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: layout.canvasW,
            height: layout.canvasH,
            child: TemplateCanvas(
              layout: layout,
              skin: skin,
              filters: const [],
              photos: const [],
              captionText: captionText,
              captionColor: captionColor,
              displayWidth: layout.canvasW,
              hideChrome: false,
              catalogBase: catalogBase,
            ),
          ),
        ),
      ),
    );
  }
}
