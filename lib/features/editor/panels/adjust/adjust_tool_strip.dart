import 'package:material_ui/material_ui.dart';

import '../../../../l10n/strings.dart';
import 'adjust_tools.dart';

/// Horizontal Atur tool picker (icon + label, orange when active).
class AdjustToolStrip extends StatelessWidget {
  final int active;
  final ValueChanged<int> onPick;

  const AdjustToolStrip({
    super.key,
    required this.active,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 64,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: adjustTools.length,
        separatorBuilder: (_, _) => const SizedBox(width: 4),
        itemBuilder: (_, i) {
          final tool = adjustTools[i];
          final isActive = i == active;
          final color = isActive ? scheme.primary : scheme.onSurface;
          return InkWell(
            onTap: () => onPick(i),
            child: SizedBox(
              width: 64,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(tool.icon, color: color),
                  const SizedBox(height: 2),
                  Text(
                    tr(context, tool.labelKey),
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
    );
  }
}
