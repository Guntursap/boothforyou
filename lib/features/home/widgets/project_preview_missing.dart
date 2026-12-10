import 'package:material_ui/material_ui.dart';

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
