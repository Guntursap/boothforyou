import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';

/// Baris chip kategori picker template; tinggi mengikuti skala font sistem.
class CategoryChips extends StatelessWidget {
  final List<String> labels;
  final String Function(String) titleOf;
  final String selected;
  final ValueChanged<String> onPick;

  const CategoryChips({
    super.key,
    required this.labels,
    required this.titleOf,
    required this.selected,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.gapL,
        vertical: AppTokens.gapS,
      ),
      child: Row(
        children: [
          for (final id in labels)
            Padding(
              padding: const EdgeInsets.only(right: AppTokens.gap),
              child: InkWell(
                onTap: () => onPick(id),
                borderRadius: BorderRadius.circular(999),
                child: AnimatedContainer(
                  duration: AppTokens.motionFast,
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: id == selected ? s.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: id == selected ? s.primary : s.outline,
                    ),
                  ),
                  child: Text(
                    titleOf(id),
                    style: TextStyle(
                      fontSize: AppTokens.fontBody,
                      fontWeight: FontWeight.w600,
                      color: id == selected ? s.onPrimary : s.onSurface,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
