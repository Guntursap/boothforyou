import 'package:material_ui/material_ui.dart';

import '../../../core/render/photo_adjust.dart';
import '../../../l10n/strings.dart';
import 'adjust/adjust_tool_strip.dart';
import 'adjust/adjust_tools.dart';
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
    // Tanpa seleksi panel tetap memakai geometri yang sama; hanya control
    // yang dinonaktifkan supaya tinggi panel tidak ikut berubah.
    final enabled = widget.hasSelection;
    final tool = adjustTools[_tool];
    return Column(
      children: [
        AdjustToolStrip(
          active: _tool,
          onPick: enabled ? (i) => setState(() => _tool = i) : (_) {},
        ),
        SliderActionRow(
          value: tool.read(widget.adjust),
          min: -1,
          max: 1,
          padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
          onChanged: enabled
              ? (v) => widget.onChanged(tool.write(widget.adjust, v))
              : (_) {},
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
