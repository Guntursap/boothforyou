import 'package:flutter/material.dart';

import '../../../core/catalogue/models.dart';
import 'panel_widgets.dart';

/// Filter carousel. Butuh foto terpilih dulu, seperti original.
class FilterPanel extends StatelessWidget {
  final List<FilterDef> filters;
  final String activeId;
  final bool hasSelection;
  final void Function(FilterDef) onPick;

  const FilterPanel({
    super.key,
    required this.filters,
    required this.activeId,
    required this.hasSelection,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    if (!hasSelection) return const SelectHint();
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: filters.length,
      separatorBuilder: (_, _) => const SizedBox(width: 10),
      itemBuilder: (_, i) {
        final f = filters[i];
        final active = f.id == activeId;
        return InkWell(
          onTap: () => onPick(f),
          child: Column(
            children: [
              Container(
                width: 64,
                height: 84,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: active
                      ? Border.all(
                          color:
                              Theme.of(context).colorScheme.primary,
                          width: 2)
                      : null,
                  color: Theme.of(context).colorScheme.surface,
                ),
                clipBehavior: Clip.antiAlias,
                // Schematic placeholder like the original, not a live
                // photo render.
                child: Center(
                  child: Icon(Icons.auto_awesome_outlined,
                      size: 28,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurfaceVariant),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                f.name,
                style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.onSurface),
              ),
            ],
          ),
        );
      },
    );
  }
}
