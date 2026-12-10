import 'package:material_ui/material_ui.dart';

import '../../../../core/catalogue/models.dart';
import '../../../../core/filter/lut_filter.dart';
import '../../../../core/image/photo_source.dart';
import '../../../../core/render/photo_adjust.dart';

/// One filter carousel tile: live photo thumbnail with the filter
/// applied, or a placeholder when no photo is selected.
class FilterTile extends StatelessWidget {
  final FilterDef filter;
  final PhotoSource? photo;
  final SlotCrop crop;
  final bool active;
  final VoidCallback onTap;

  const FilterTile({
    super.key,
    required this.filter,
    required this.photo,
    required this.crop,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 64,
            height: 84,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: active
                  ? Border.all(color: scheme.primary, width: 2)
                  : Border.all(color: scheme.outlineVariant),
              color: scheme.surface,
            ),
            clipBehavior: Clip.antiAlias,
            child: photo == null
                ? Center(
                    child: Icon(
                      Icons.auto_awesome_outlined,
                      size: 28,
                      color: scheme.onSurfaceVariant,
                    ),
                  )
                : FilteredPhoto(
                    photo: photo!,
                    filter: filter,
                    adjust: PhotoAdjust(
                      intensity: filter.defaultIntensity,
                    ),
                    crop: crop,
                    width: 64,
                    height: 84,
                  ),
          ),
          const SizedBox(height: 2),
          Text(
            filter.name,
            style: TextStyle(
              fontSize: 11,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
