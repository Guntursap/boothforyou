import 'package:material_ui/material_ui.dart';

import '../../../core/catalogue/models.dart';
import '../../../core/image/photo_source.dart';
import '../../../core/render/photo_adjust.dart';
import '../../../l10n/strings.dart';
import 'common/slider_action_row.dart';
import 'filter/filter_strip.dart';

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
    // Tanpa seleksi panel tetap memakai geometri yang sama; hanya control
    // yang dinonaktifkan supaya tinggi panel tidak ikut berubah.
    final enabled = hasSelection;
    return Column(
      children: [
        Expanded(
          child: FilterStrip(
            filters: filters,
            activeId: activeId,
            photo: photo,
            crop: crop,
            onPick: enabled ? onPick : (_) {},
          ),
        ),
        SliderActionRow(
          value: intensity,
          onChanged: enabled ? onIntensity : (_) {},
          leading: Text(
            tr(context, 'intensity'),
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          actions: [
            TextButton(
              onPressed: onApplyAll,
              child: Text(tr(context, 'applyAll')),
            ),
          ],
        ),
      ],
    );
  }
}
