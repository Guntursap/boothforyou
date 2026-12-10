import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../core/catalogue/catalogue_repository.dart';
import '../../core/catalogue/models.dart';
import '../../core/env/app_env.dart';

/// Buka editor untuk proyek yang sudah ada. Satu tempat untuk extra-map
/// `/editor`, dipakai tile home dan menu tile.
void openEditor(
  BuildContext context, {
  required AppEnv env,
  required Catalogue catalogue,
  required LayoutTemplate template,
  required String projectId,
}) {
  context.push(
    '/editor',
    extra: {
      'env': env,
      'template': template,
      'catalogue': catalogue,
      'projectId': projectId,
    },
  );
}
