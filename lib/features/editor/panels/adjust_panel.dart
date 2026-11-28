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

  const _SliderRow(
      {required this.label,
      required this.value,
      required this.onChanged});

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
