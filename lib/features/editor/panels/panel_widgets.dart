import 'package:flutter/material.dart';

import '../../../core/catalogue/models.dart';
import '../../../l10n/strings.dart';
import '../../../widgets/template_canvas.dart';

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

/// Contain-fit full [TemplateCanvas] (empty slots) of [layout] dressed in
/// [skin] — same dressed render as the original bingkai carousel.
class SkinThumbMini extends StatelessWidget {
  final LayoutTemplate layout;
  final SkinDef skin;
  final double w;
  final double h;
  final String captionText;
  final Color? captionColor;
  final String catalogBase;
  const SkinThumbMini({
    super.key,
    required this.layout,
    required this.skin,
    this.w = 76.0,
    this.h = 104.0,
    this.captionText = '',
    this.captionColor,
    this.catalogBase = '',
  });
  @override
  Widget build(BuildContext context) {
    // Design-space canvas, then FittedBox contain into (w, h) so aspect
    // matches the main editor canvas (Play parity).
    return SizedBox(
      width: w,
      height: h,
      child: Center(
        child: FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: layout.canvasW,
            height: layout.canvasH,
            child: TemplateCanvas(
              layout: layout,
              skin: skin,
              filters: const [],
              photos: const [],
              captionText: captionText,
              captionColor: captionColor,
              displayWidth: layout.canvasW,
              hideChrome: false,
              catalogBase: catalogBase,
            ),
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
