import 'package:flutter/material.dart';

import '../../../core/catalogue/models.dart';
import '../../../widgets/template_canvas.dart';

/// Preview proyek: canvas template tanpa foto, memakai tanggal caption
/// hari ini (sama seperti kartu home sebelumnya).
class ProjectPreview extends StatelessWidget {
  final LayoutTemplate template;
  final SkinDef skin;
  final FilterDef filter;
  final String catalogBase;

  const ProjectPreview({
    super.key,
    required this.template,
    required this.skin,
    required this.filter,
    required this.catalogBase,
  });

  @override
  Widget build(BuildContext context) {
    return FittedBox(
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
        displayWidth: template.canvasW,
        catalogBase: catalogBase,
      ),
    );
  }
}

/// Placeholder bila template proyek sudah tidak ada di katalog.
class ProjectPreviewMissing extends StatelessWidget {
  const ProjectPreviewMissing({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: scheme.surfaceContainerHighest,
      child: Icon(
        Icons.broken_image_outlined,
        color: scheme.onSurfaceVariant,
      ),
    );
  }
}
