import 'package:flutter/material.dart';

/// Horizontal color row with a title and optional trailing preview.
class ColorSectionRow extends StatelessWidget {
  final String title;
  final List<Color> colors;
  final Color? selected;
  final void Function(Color) onPick;
  final Widget? trailing;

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
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title)),
              trailing ?? const SizedBox.shrink(),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final c in colors)
                InkWell(
                  onTap: () => onPick(c),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: selected == c
                          ? Border.all(
                              color: const Color(0xFFF0A35E),
                              width: 2.5,
                            )
                          : Border.all(
                              color: Theme.of(
                                context,
                              ).colorScheme.outlineVariant,
                            ),
                    ),
                    child: selected == c
                        ? Icon(
                            Icons.check,
                            size: 18,
                            color: c.computeLuminance() > 0.5
                                ? Colors.black
                                : Colors.white,
                          )
                        : null,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
