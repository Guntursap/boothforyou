import 'package:flutter/material.dart';

import '../../../l10n/strings.dart';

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
    return AppBar(
      leadingWidth: 54,
      leading: Padding(
        padding: const EdgeInsets.only(left: 16),
        child: Center(
          child: Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: Color(0xFF1F1F1F),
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
              InkWell(
                onTap: onRename,
                child: const Icon(
                  Icons.edit_outlined,
                  size: 14,
                  color: Color(0xFF8E8E93),
                ),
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
            decoration: const BoxDecoration(
              color: Color(0xFF1F1F1F),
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
          padding: const EdgeInsets.only(right: 8, top: 6, bottom: 6),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFF2994A),
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              iconSize: 20,
            ),
            onPressed: busy ? null : onExport,
            icon: busy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(),
                  )
                : const Icon(Icons.download_outlined, size: 20),
            label: Text(tr(context, 'exportBtn')),
          ),
        ),
      ],
    );
  }
}
