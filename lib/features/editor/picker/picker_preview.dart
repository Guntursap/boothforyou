import 'package:material_ui/material_ui.dart';

import '../../../core/catalogue/models.dart';
import '../../../core/image/image_loader.dart';
import '../../../widgets/strip_thumb.dart';
import '../../../widgets/template_canvas.dart';

/// Isi kartu picker: canvas dressed (preset) atau skema StripThumb.
/// Keduanya dibungkus padding + `FittedBox(contain)` supaya strip tinggi,
/// kotak, maupun landscape 3:1 tampil proporsional tanpa terpotong.
class PickerPreview extends StatelessWidget {
  final LayoutTemplate template;
  final SkinDef skin;
  final bool dressed;
  final FilterDef filter;
  final double width;

  /// Image loader override (golden/capture tests pre-load assets).
  final AssetImageLoader? loader;

  const PickerPreview({
    super.key,
    required this.template,
    required this.skin,
    required this.dressed,
    required this.filter,
    required this.width,
    this.loader,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Center(
          child: FittedBox(
            fit: BoxFit.contain,
            child: dressed
                ? TemplateCanvas(
                    layout: template,
                    skin: skin,
                    filters: [filter],
                    photos: const [],
                    captionText: template.caption?.resolve(
                          DateTime.now(),
                          locale: Localizations.localeOf(context).languageCode,
                        ) ??
                        '',
                    displayWidth: width,
                    loader: loader,
                  )
                : ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: StripThumb(
                      template: template,
                      width: width,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
