import 'package:material_ui/material_ui.dart';

import '../../../l10n/strings.dart';
import '../../../widgets/ui/library_animated_shadow_button.dart';

/// Editor top bar: back, project name + rename, undo, export.
///
/// Pure view: every action arrives as a callback.
class EditorAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String projectName;
  final String subtitle;
  final bool canUndo;
  final bool busy;
  final VoidCallback onBack;
  final VoidCallback onRename;
  final VoidCallback onUndo;
  final VoidCallback onExport;

  const EditorAppBar({
    super.key,
    required this.projectName,
    required this.subtitle,
    required this.canUndo,
    required this.busy,
    required this.onBack,
    required this.onRename,
    required this.onUndo,
    required this.onExport,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppBar(
      leadingWidth: 54,
      leading: Padding(
        padding: const EdgeInsets.only(left: 16),
        child: Center(
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: scheme.surfaceContainer,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.arrow_back, size: 20),
              onPressed: onBack,
            ),
          ),
        ),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  projectName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 17),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: onRename,
                tooltip: tr(context, 'renameTitle'),
                icon: Icon(
                  Icons.edit_outlined,
                  size: 14,
                  color: scheme.onSurfaceVariant,
                ),
                iconSize: 14,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(width: 32, height: 32),
              ),
            ],
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.normal,
            ),
          ),
        ],
      ),
      actions: [
        Center(
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: scheme.surfaceContainer,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.undo_outlined, size: 20),
              onPressed: canUndo ? onUndo : null,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Padding(
          padding: const EdgeInsets.only(right: 8, top: 4, bottom: 4),
          child: LibraryAnimatedShadowButton(
            label: tr(context, 'exportBtn'),
            icon: Icons.download_outlined,
            busy: busy,
            onPressed: busy ? null : onExport,
          ),
        ),
      ],
    );
  }
}
