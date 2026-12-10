import 'package:material_ui/material_ui.dart';

import '../../../core/catalogue/models.dart';
import '../../../core/image/image_loader.dart';
import '../../../core/image/photo_source.dart';
import '../../../core/render/photo_adjust.dart';
import '../../../widgets/template_canvas.dart';
import 'photos_ready_overlay.dart';

/// Preview proyek di tile Home: canvas dengan foto, crop, grading, caption
/// yang sama dengan editor.
///
/// [filters] wajib berisi satu [FilterDef] per slot bila ada foto yang
/// terisi. [loading] menutup tile dengan indikator; indikator yang sama
/// juga menutupi canvas sampai semua foto selesai dimuat.
class ProjectPreview extends StatelessWidget {
  final LayoutTemplate template;
  final SkinDef skin;
  final List<FilterDef> filters;
  final List<PhotoAdjust> adjusts;
  final List<bool> mirrored;
  final List<SlotCrop> crops;
  final List<PhotoSource?> photos;
  final String captionText;
  final Color? background;
  final Color? captionColor;
  final bool loading;

  /// Image loader override (golden/capture tests pre-load assets).
  final AssetImageLoader? loader;

  const ProjectPreview({
    super.key,
    required this.template,
    required this.skin,
    required this.captionText,
    this.filters = const [],
    this.adjusts = const [],
    this.mirrored = const [],
    this.crops = const [],
    this.photos = const [],
    this.background,
    this.captionColor,
    this.loading = false,
    this.loader,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) return const TileLoading();
    return PhotosReadyOverlay(
      photos: photos,
      builder: (onReady) => FittedBox(
        fit: BoxFit.contain,
        child: TemplateCanvas(
          layout: template,
          skin: skin,
          filters: filters,
          adjusts: adjusts,
          mirrored: mirrored,
          initialCrops: crops,
          photos: photos,
          captionText: captionText,
          backgroundOverride: background,
          captionColor: captionColor,
          displayWidth: template.canvasW,
          photoMaxEdge: 512,
          onPhotoReady: onReady,
          loader: loader,
        ),
      ),
    );
  }
}
