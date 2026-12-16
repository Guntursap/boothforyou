import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/catalogue/catalogue_repository.dart';
import '../../../core/catalogue/models.dart';
import '../../../core/env/app_env.dart';
import '../../../data/repositories/project_repository.dart';
import '../../../l10n/strings.dart';
import '../../settings/special_lock_sheet.dart';

/// Buat proyek baru dari template terpilih lalu buka editor (atau sheet kunci
/// bila template masih terkunci).
Future<void> openPickedTemplate(
  BuildContext context,
  WidgetRef ref, {
  required LayoutTemplate template,
  required Catalogue catalogue,
  required AppEnv env,
  required SkinDef? skin,
  required bool locked,
  String? heroTag,
}) async {
  if (locked) {
    await showSpecialLockSheet(context, ref);
    return;
  }
  final repo = ref.read(projectsProvider.notifier);
  final now = DateTime.now();
  final day = now.day.toString().padLeft(2, '0');
  final month = now.month.toString().padLeft(2, '0');
  final base = tr(context, 'untitled')
      .replaceAll(' {n}', '')
      .replaceAll('{n}', '');
  final p = await repo.create(
    name: '$base $day/$month/${now.year}',
    templateId: template.id,
    skinId: skin?.id ?? 'plain',
  );
  if (context.mounted) {
    context.push(
      '/editor',
      extra: {
        'env': env,
        'template': template,
        'catalogue': catalogue,
        'projectId': p.id,
        'heroTag': ?heroTag,
      },
    );
  }
}
