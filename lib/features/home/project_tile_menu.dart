import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../components/project_menu.dart';
import '../../core/catalogue/catalogue_repository.dart';
import '../../core/env/app_env.dart';
import '../../core/widgets/rename_project_dialog.dart';
import '../../data/models/project.dart';
import '../../data/repositories/project_repository.dart';
import '../../l10n/strings.dart';
import 'home_format.dart';
import 'project_actions.dart';

/// Menu "..." pada tile proyek: edit / duplikat / rename / hapus.
Future<void> showProjectTileMenu(
  BuildContext context,
  WidgetRef ref,
  Project p, {
  required AppEnv env,
  required Catalogue catalogue,
}) async {
  final action = await showProjectMenuSheet(
    context,
    title: p.name,
    items: [
      ProjectMenuItem(
        icon: Icons.edit_outlined,
        label: tr(context, 'menuEdit'),
        value: 'edit',
      ),
      ProjectMenuItem(
        icon: Icons.copy_outlined,
        label: tr(context, 'menuDuplicate'),
        value: 'duplicate',
      ),
      ProjectMenuItem(
        icon: Icons.drive_file_rename_outline,
        label: tr(context, 'renameTitle'),
        value: 'rename',
      ),
      ProjectMenuItem(
        icon: Icons.delete_outlined,
        label: tr(context, 'delete'),
        value: 'delete',
        danger: true,
      ),
    ],
  );
  if (!context.mounted || action == null) return;
  final notifier = ref.read(projectsProvider.notifier);
  switch (action) {
    case 'edit':
      final t = templateOf(catalogue, p.templateId);
      if (t != null && context.mounted) {
        openEditor(
          context,
          env: env,
          catalogue: catalogue,
          template: t,
          projectId: p.id,
        );
      }
    case 'duplicate':
      await notifier.duplicate(p.id);
    case 'rename':
      final name = await showRenameProjectDialog(context, p.name);
      if (name != null) await notifier.rename(p.id, name);
    case 'delete':
      await _confirmDelete(context, ref, p);
  }
}

Future<void> _confirmDelete(
  BuildContext context,
  WidgetRef ref,
  Project p,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
      title: Text(tr(context, 'deleteAsk')),
      content: Text(
        tr(context, 'deleteBody'),
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(tr(context, 'cancel')),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () => Navigator.pop(context, true),
          child: Text(tr(context, 'delete')),
        ),
      ],
    ),
  );
  if (ok == true) {
    await ref.read(projectsProvider.notifier).remove(p.id);
  }
}
