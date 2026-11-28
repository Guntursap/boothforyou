import 'package:flutter/material.dart';

import '../../../core/render/photo_adjust.dart';
import '../../../l10n/strings.dart';
import 'panel_widgets.dart';

/// Atur panel: 6 tool icons, one slider for the active tool,
/// Reset + Terapkan ke semua (mirroring the original).
class AdjustPanel extends StatefulWidget {
  final PhotoAdjust adjust;
  final bool hasSelection;
  final void Function(PhotoAdjust) onChanged;
  final VoidCallback? onReset;
  final VoidCallback? onApplyAll;

  const AdjustPanel({
    super.key,
    required this.adjust,
    required this.hasSelection,
    required this.onChanged,
    this.onReset,
    this.onApplyAll,
  });

  @override
  State<AdjustPanel> createState() => _AdjustPanelState();
}

class _AdjustPanelState extends State<AdjustPanel> {
  int _tool = 0;

  double _value(PhotoAdjust a) => switch (_tool) {
    0 => a.brightness,
    1 => a.contrast,
    2 => a.saturation,
    3 => a.warmth,
    4 => a.vignette,
    _ => a.grain,
  };

  PhotoAdjust _with(PhotoAdjust a, double v) => switch (_tool) {
    0 => a.copyWith(brightness: v),
    1 => a.copyWith(contrast: v),
    2 => a.copyWith(saturation: v),
    3 => a.copyWith(warmth: v),
    4 => a.copyWith(vignette: v),
    _ => a.copyWith(grain: v),
  };

  @override
  Widget build(BuildContext context) {
    if (!widget.hasSelection) return const SelectHint();
    const icons = [
      Icons.brightness_6_outlined,
      Icons.contrast_outlined,
      Icons.palette_outlined,
      Icons.thermostat_outlined,
      Icons.vignette_outlined,
      Icons.grain_outlined,
    ];
    return Column(
      children: [
        SizedBox(
          height: 64,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: 6,
            separatorBuilder: (_, _) => const SizedBox(width: 4),
            itemBuilder: (_, i) {
              final active = i == _tool;
              final color = active
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.onSurface;
              final label = [
                tr(context, 'brightness'),
                tr(context, 'contrast'),
                tr(context, 'saturation'),
                tr(context, 'warmth'),
                tr(context, 'vignette'),
                tr(context, 'grain'),
              ][i];
              return InkWell(
                onTap: () => setState(() => _tool = i),
                child: SizedBox(
                  width: 64,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icons[i], color: color),
                      const SizedBox(height: 2),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: color),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
          child: Row(
            children: [
              Expanded(
                child: Slider(
                  value: _value(widget.adjust).clamp(-1.0, 1.0),
                  min: -1,
                  max: 1,
                  onChanged: (v) => widget.onChanged(_with(widget.adjust, v)),
                ),
              ),
              TextButton(
                onPressed: widget.onReset,
                child: Text(tr(context, 'reset')),
              ),
              TextButton(
                onPressed: widget.onApplyAll,
                child: Text(tr(context, 'applyAll')),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
