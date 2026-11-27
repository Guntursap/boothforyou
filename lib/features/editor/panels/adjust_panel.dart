import 'package:flutter/material.dart';

import '../../../core/render/photo_adjust.dart';
import '../../../l10n/strings.dart';
import 'panel_widgets.dart';

/// Atur panel: 7 slider grading. Butuh foto terpilih dulu.
class AdjustPanel extends StatelessWidget {
  final PhotoAdjust adjust;
  final bool hasSelection;
  final void Function(PhotoAdjust) onChanged;

  const AdjustPanel({
    super.key,
    required this.adjust,
    required this.hasSelection,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (!hasSelection) return const SelectHint();
    return ListView(
      padding: const EdgeInsets.symmetric(
          horizontal: 16, vertical: 6),
      children: [
        _SliderRow(
            label: tr(context, 'brightness'),
            value: adjust.brightness,
            onChanged: (v) =>
                onChanged(adjust.copyWith(brightness: v))),
        _SliderRow(
            label: tr(context, 'contrast'),
            value: adjust.contrast,
            onChanged: (v) =>
                onChanged(adjust.copyWith(contrast: v))),
        _SliderRow(
            label: tr(context, 'saturation'),
            value: adjust.saturation,
            onChanged: (v) =>
                onChanged(adjust.copyWith(saturation: v))),
        _SliderRow(
            label: tr(context, 'warmth'),
            value: adjust.warmth,
            onChanged: (v) =>
                onChanged(adjust.copyWith(warmth: v))),
        _SliderRow(
            label: tr(context, 'vignette'),
            value: adjust.vignette,
            onChanged: (v) =>
                onChanged(adjust.copyWith(vignette: v))),
        _SliderRow(
            label: tr(context, 'grain'),
            value: adjust.grain,
            onChanged: (v) =>
                onChanged(adjust.copyWith(grain: v))),
        _SliderRow(
            label: tr(context, 'intensity'),
            value: adjust.intensity * 2 - 1,
            onChanged: (v) => onChanged(adjust.copyWith(
                intensity: ((v + 1) / 2).clamp(0.0, 1.0)))),
      ],
    );
  }
}

class _SliderRow extends StatelessWidget {
  final String label;
  final double value;
  final void Function(double) onChanged;

  const _SliderRow(
      {required this.label,
      required this.value,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 86,
          child: Text(label,
              style: TextStyle(
                  fontSize: 13,
                  color: Theme.of(context).colorScheme.onSurface)),
        ),
        Expanded(
          child: Slider(
            value: value.clamp(-1.0, 1.0),
            min: -1,
            max: 1,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
