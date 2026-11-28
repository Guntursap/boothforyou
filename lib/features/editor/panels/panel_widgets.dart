import 'package:flutter/material.dart';

import '../../../core/catalogue/models.dart';
import '../../../core/render/skin_painter.dart';
import '../../../l10n/strings.dart';

/// Shared bits panel editor. Murni (props in, callback out), dipakai
/// ulang antar panel tanpa bawa state editor.

/// Compact PRO marker for panel minis.
class ProBadge extends StatelessWidget {
  const ProBadge({super.key});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFA8A25E),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Text(
        'PRO',
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      ),
    );
  }
}

/// Green "new" star for fresh skins.
class NewStarBadge extends StatelessWidget {
  const NewStarBadge({super.key});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: const BoxDecoration(
        color: Color(0xFF7CB342),
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.star, size: 14, color: Colors.white),
    );
  }
}

/// Small full-strip render of [layout] dressed in [skin], with white slot
/// placeholders and an optional caption pill, like the original carousel.
class SkinThumbMini extends StatelessWidget {
  final LayoutTemplate layout;
  final SkinDef skin;
  final double w;
  final double h;
  final String captionText;
  final Color? captionColor;
  const SkinThumbMini({
    super.key,
    required this.layout,
    required this.skin,
    this.w = 76.0,
    this.h = 104.0,
    this.captionText = '',
    this.captionColor,
  });
  @override
  Widget build(BuildContext context) {
    final scale = (w / layout.canvasW < h / layout.canvasH)
        ? w / layout.canvasW
        : h / layout.canvasH;
    final sw = layout.canvasW * scale;
    final sh = layout.canvasH * scale;
    return SizedBox(
      width: w,
      height: h,
      child: Center(
        child: SizedBox(
          width: sw,
          height: sh,
          child: Stack(
            children: [
              Positioned.fill(
                child: SkinBackground(layout: layout, skin: skin, scale: scale),
              ),
              for (final s in layout.slots)
                Positioned(
                  left: s.x * scale,
                  top: s.y * scale,
                  width: s.w * scale,
                  height: s.h * scale,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.all(
                        Radius.circular(s.displayRadius(scale).x),
                      ),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outlineVariant,
                        width: 1,
                      ),
                    ),
                  ),
                ),
              if (captionText.isNotEmpty && layout.caption != null)
                Positioned(
                  left: layout.caption!.x * scale,
                  top: layout.caption!.y * scale,
                  width: layout.caption!.w * scale,
                  height: layout.caption!.h * scale,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        captionText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: (layout.caption!.fontSize * scale).clamp(
                            4.0,
                            10.0,
                          ),
                          fontWeight: FontWeight.w700,
                          color: captionColor ?? Colors.black87,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Panel mini tile background: near-black in dark mode, warm paper in
/// light mode, like the original carousel tiles.
Color panelTileBg(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF1C1C1E)
    : const Color(0xFFE9E4DE);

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
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title)),
              trailing ?? const SizedBox.shrink(),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: colors.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                final c = colors[i];
                final active = selected == c;
                return InkWell(
                  onTap: () => onPick(c),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: active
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
                    child: active
                        ? Icon(
                            Icons.check,
                            color: c.computeLuminance() > 0.5
                                ? Colors.black
                                : Colors.white,
                          )
                        : null,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Label + orange switch row used by the Teks panel.
class ToggleRow extends StatelessWidget {
  final String label;
  final bool value;
  final void Function(bool) onChanged;
  const ToggleRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 15,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        Switch(
          value: value,
          activeThumbColor: const Color(0xFFF0A35E),
          activeTrackColor: const Color(0xFFF0A35E).withValues(alpha: 0.4),
          onChanged: onChanged,
        ),
      ],
    );
  }
}

/// Hint shown when Filter/Atur need a selected photo first.
class SelectHint extends StatelessWidget {
  const SelectHint({super.key});
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.touch_app_outlined,
            size: 40,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            tr(context, 'selectPhotoFirst'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
