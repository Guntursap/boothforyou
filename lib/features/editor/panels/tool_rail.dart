import 'package:flutter/material.dart';

import '../../../l10n/strings.dart';
import '../editor_controller.dart';

/// Bottom tool rail: Foto/Layout/Bingkai/Filter/Atur/Teks.
class ToolRail extends StatelessWidget {
  final EditorTool tool;
  final void Function(EditorTool) onPick;

  const ToolRail(
      {super.key, required this.tool, required this.onPick});

  @override
  Widget build(BuildContext context) {
    final items = [
      (EditorTool.foto, Icons.image_outlined, tr(context, 'toolFoto')),
      (EditorTool.layout, Icons.grid_view_outlined,
          tr(context, 'toolLayout')),
      (EditorTool.bingkai, Icons.crop_original,
          tr(context, 'toolBingkai')),
      (EditorTool.filter, Icons.filter_vintage_outlined,
          tr(context, 'toolFilter')),
      (EditorTool.atur, Icons.tune_outlined, tr(context, 'toolAtur')),
      (EditorTool.teks, Icons.text_fields_outlined,
          tr(context, 'toolTeks')),
    ];
    return Container(
      // Play parity: bar ~67px @1080p (icon 28 + label 11 + gaps).
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        border: Border(
            top: BorderSide(
                color: Theme.of(context).colorScheme.outline)),
      ),
      child: Row(
        children: [
          for (final (t, icon, label) in items)
            Expanded(
              child: InkWell(
                onTap: () => onPick(t),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon,
                        color: t == tool
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      style: TextStyle(
                          fontSize: 11,
                          color: t == tool
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
