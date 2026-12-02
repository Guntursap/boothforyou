import 'package:flutter/material.dart';

import '../../../core/catalogue/models.dart';
import '../../../widgets/strip_thumb.dart';
import '../../../widgets/template_canvas.dart';

/// Isi kartu picker: canvas dressed (preset) atau skema StripThumb.
class PickerPreview extends StatelessWidget {
  final LayoutTemplate template;
  final SkinDef skin;
  final bool dressed;
  final FilterDef filter;
  final String catalogBase;
  final double width;

  const PickerPreview({
    super.key,
    required this.template,
    required this.skin,
    required this.dressed,
    required this.filter,
    required this.catalogBase,
    required this.width,
  });

  @override
  Widget build(BuildContext context) {
    return dressed
        ? ColoredBox(
            color: const Color(0xFF1C1C1E),
            child: Center(
              child: FittedBox(
                fit: BoxFit.contain,
                child: TemplateCanvas(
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
                  catalogBase: catalogBase,
                ),
              ),
            ),
          )
        : ColoredBox(
            color: const Color(0xFF1C1C1E),
            child: Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: StripThumb(
                  template: template,
                  width: width * 0.42,
                ),
              ),
            ),
          );
  }
}
