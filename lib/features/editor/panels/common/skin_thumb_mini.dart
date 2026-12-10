import 'package:material_ui/material_ui.dart';

import '../../../../core/catalogue/models.dart';
import '../../../../core/image/image_loader.dart';
import '../../../../widgets/template_canvas.dart';

/// Contain-fit full [TemplateCanvas] of [layout] dressed in [skin] — the way
/// the original Bingkai carousel draws its tiles: whole skin, no caption, no
/// empty-slot plus (`ref_colour_panel/README.md`).
class SkinThumbMini extends StatelessWidget {
  final LayoutTemplate layout;
  final SkinDef skin;
  final double w;
  final double h;

  /// Image loader override (golden/capture tests pre-load assets).
  final AssetImageLoader? loader;

  const SkinThumbMini({
    super.key,
    required this.layout,
    required this.skin,
    this.w = 70.0,
    this.h = 88.0,
    this.loader,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: w,
      height: h,
      child: FittedBox(
        fit: BoxFit.contain,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: layout.canvasW,
          height: layout.canvasH,
          child: TemplateCanvas(
            layout: layout,
            skin: skin,
            filters: const [],
            photos: const [],
            displayWidth: layout.canvasW,
            captionText: '',
            thumbnail: true,
            loader: loader,
          ),
        ),
      ),
    );
  }
}
