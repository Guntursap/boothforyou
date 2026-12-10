import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';

/// Project rename dialog, mirroring `rename_project_dialog.dart`.
/// Returns the new name, or null when cancelled/empty.
Future<String?> showRenameProjectDialog(
    BuildContext context, String initial) {
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
      title: Text(tr(context, 'renameTitle')),
      content: TextField(
        controller: c,
        autofocus: true,
        maxLength: 40,
        style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
        decoration: InputDecoration(
          hintText: tr(context, 'renameHint'),
          hintStyle:
              TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        onSubmitted: (_) =>
            Navigator.pop(context, c.text.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr(context, 'cancel'),
              style:
                  TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant))),
        FilledButton(
          style: FilledButton.styleFrom(
              minimumSize: const Size(0, 44)),
          onPressed: () {
            final v = c.text.trim();
            Navigator.pop(context, v.isEmpty ? null : v);
          },
          child: Text(tr(context, 'save')),
        ),
      ],
    ),
  );
}
