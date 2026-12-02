import 'package:flutter/material.dart';

import '../../../core/render/photo_adjust.dart';
import '../../../l10n/strings.dart';
import 'adjust/adjust_tool_strip.dart';
import 'adjust/adjust_tools.dart';
import 'common/select_hint.dart';
import 'common/slider_action_row.dart';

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

  @override
  Widget build(BuildContext context) {
    if (!widget.hasSelection) return const SelectHint();
    final tool = adjustTools[_tool];
    return Column(
      children: [
        AdjustToolStrip(
          active: _tool,
          onPick: (i) => setState(() => _tool = i),
        ),
        SliderActionRow(
          value: tool.read(widget.adjust),
          min: -1,
          max: 1,
          padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
          onChanged: (v) => widget.onChanged(tool.write(widget.adjust, v)),
          actions: [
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
      ],
    );
  }
}
