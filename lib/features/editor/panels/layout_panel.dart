import 'package:material_ui/material_ui.dart';

import '../../../core/catalogue/models.dart';
import '../../../l10n/strings.dart';
import 'layout/layout_tile.dart';

/// Layout carousel: same-category templates, orange active frame.
class LayoutPanel extends StatelessWidget {
  final List<LayoutTemplate> templates;
  final String activeId;
  final void Function(LayoutTemplate) onPick;
  final Set<String> lockedTemplateIds;

  const LayoutPanel({
    super.key,
    required this.templates,
    required this.activeId,
    required this.onPick,
    this.lockedTemplateIds = const {},
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: Text(
            tr(context, 'layoutTitle'),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        Expanded(
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            itemCount: templates.length,
            separatorBuilder: (_, _) => const SizedBox(width: 9),
            itemBuilder: (_, i) {
              final t = templates[i];
              return LayoutTile(
                template: t,
                active: t.id == activeId,
                locked: lockedTemplateIds.contains(t.id),
                onTap: () => onPick(t),
              );
            },
          ),
        ),
      ],
    );
  }
}
