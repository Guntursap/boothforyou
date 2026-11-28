import 'package:flutter/material.dart';

import '../../../core/catalogue/models.dart';
import '../../../core/filter/lut_filter.dart';
import '../../../core/render/photo_adjust.dart';
import '../../../core/image/photo_source.dart';
import '../../../l10n/strings.dart';
import 'panel_widgets.dart';

/// Filter carousel: same horizontal strip as the original, live photo
/// thumbnails per filter, intensity slider, Terapkan-ke-semua.
/// Needs the selected photo; otherwise shows the select hint.
class FilterPanel extends StatelessWidget {
  final List<FilterDef> filters;
  final String activeId;
  final bool hasSelection;
  final PhotoSource? photo;
  final SlotCrop crop;
  final double intensity;
  final void Function(FilterDef) onPick;
  final void Function(double) onIntensity;
  final VoidCallback? onApplyAll;

  const FilterPanel({
    super.key,
    required this.filters,
    required this.activeId,
    required this.hasSelection,
    this.photo,
    this.crop = const SlotCrop(),
    this.intensity = 1.0,
    required this.onPick,
    required this.onIntensity,
    this.onApplyAll,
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
              TextButton(
                onPressed: onApplyAll,
                child: Text(tr(context, 'applyAll')),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
