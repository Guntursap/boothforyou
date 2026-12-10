import 'package:material_ui/material_ui.dart';

import '../../../../core/catalogue/models.dart';
import '../../../../core/image/photo_source.dart';
import '../../../../core/render/photo_adjust.dart';
import 'filter_tile.dart';

/// Horizontal filter carousel.
class FilterStrip extends StatelessWidget {
  final List<FilterDef> filters;
  final String activeId;
  final PhotoSource? photo;
  final SlotCrop crop;
  final void Function(FilterDef) onPick;

  const FilterStrip({
    super.key,
    required this.filters,
    required this.activeId,
    required this.onPick,
    this.photo,
    this.crop = const SlotCrop(),
  });

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      itemCount: filters.length,
      separatorBuilder: (_, _) => const SizedBox(width: 10),
      itemBuilder: (_, i) {
        final f = filters[i];
        return FilterTile(
          filter: f,
          photo: photo,
          crop: crop,
          active: f.id == activeId,
          onTap: () => onPick(f),
        );
      },
    );
  }
}
