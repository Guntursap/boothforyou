import 'package:flutter/material.dart';

import '../../../core/catalogue/models.dart';
import '../../../l10n/strings.dart';
import '../../../widgets/strip_thumb.dart';
import 'panel_widgets.dart';

/// Layout carousel: same-category templates, orange active frame.
class LayoutPanel extends StatelessWidget {
  final List<LayoutTemplate> templates;
  final String activeId;
  final void Function(LayoutTemplate) onPick;

  const LayoutPanel({
    super.key,
    required this.templates,
    required this.activeId,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    const orange = Color(0xFFF0A35E);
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
              final active = t.id == activeId;
              final count = tr(
                context,
                'photosCount',
              ).replaceAll('{n}', '${t.slots.length}');
              return Semantics(
                label: '${t.name}, $count',
                button: true,
                child: InkWell(
                  onTap: () => onPick(t),
                  child: Column(
                    children: [
                      Container(
                        width: 76,
                        height: 100,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: panelTileBg(context),
                          borderRadius: BorderRadius.circular(16),
                          border: active
                              ? Border.all(color: orange, width: 2)
                              : Border.all(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.outlineVariant,
                                ),
                        ),
                        child: Stack(
                          children: [
                            Center(child: StripThumb(template: t, width: 56)),
                            if (t.isPro)
                              const Positioned(
                                top: 0,
                                right: 0,
                                child: ProBadge(),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        count,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: active
                              ? FontWeight.w600
                              : FontWeight.normal,
                          color: active
                              ? orange
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
