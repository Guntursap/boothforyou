import 'package:material_ui/material_ui.dart';

/// Horizontally scrollable color row with a title and optional trailing
/// preview — matches the original Bingkai rows (`ref_colour_panel/README.md`):
/// 36 dp chips on a 52 dp pitch, no outline, green ring + white check on the
/// applied chip.
class ColorSectionRow extends StatelessWidget {
  final String title;
  final List<Color> colors;
  final Color? selected;
  final void Function(Color) onPick;
  final Widget? trailing;

  /// Applied-swatch ring; measured on the original panel.
  static const selectedRing = Color(0xFF4FB37A);

  const ColorSectionRow({
    super.key,
    required this.title,
    required this.colors,
    required this.selected,
    required this.onPick,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                trailing ?? const SizedBox.shrink(),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: colors.length,
              itemBuilder: (_, i) => _Chip(
                color: colors[i],
                active: selected == colors[i],
                onTap: () => onPick(colors[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final Color color;
  final bool active;
  final VoidCallback onTap;

  const _Chip({
    required this.color,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 52,
      child: Center(
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 40,
            height: 40,
            child: active
                ? Container(
                    decoration: const BoxDecoration(
                      color: ColorSectionRow.selectedRing,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      // Check drawn on every applied chip, like the original.
                      child: const Icon(
                        Icons.check,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  )
                : Center(
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
