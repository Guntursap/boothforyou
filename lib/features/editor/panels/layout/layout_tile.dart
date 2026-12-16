import 'package:material_ui/material_ui.dart';

import '../../../../core/catalogue/models.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/strings.dart';
import '../../../../widgets/strip_thumb.dart';
import '../../../../widgets/ui/press_scale.dart';
import '../common/panel_badges.dart';
import '../common/panel_tile_bg.dart';

/// Satu tile karousel layout: thumb proporsional (tanpa overflow), ring aktif,
/// badge kunci, nama singkat, dan jumlah foto.
class LayoutTile extends StatelessWidget {
  final LayoutTemplate template;
  final bool active;
  final bool locked;
  final VoidCallback onTap;

  const LayoutTile({
    super.key,
    required this.template,
    required this.active,
    this.locked = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final count = tr(
      context,
      'photosCount',
    ).replaceAll('{n}', '${template.slots.length}');
    return Semantics(
      label: '${template.name}, $count',
      button: true,
      child: PressScale(
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTokens.radiusCard),
          onTap: onTap,
          child: SizedBox(
            width: 76,
            child: Column(
              children: [
                AnimatedContainer(
                  duration: AppTokens.motionFast,
                  curve: Curves.easeOut,
                  width: 76,
                  height: 86,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: panelTileBg(context),
                    borderRadius: BorderRadius.circular(AppTokens.radiusCard),
                    border: active
                        ? Border.all(color: s.primary, width: 2)
                        : Border.all(color: s.outlineVariant),
                  ),
                  child: Stack(
                    children: [
                      Center(
                        child: FittedBox(
                          fit: BoxFit.contain,
                          child: StripThumb(template: template, width: 64),
                        ),
                      ),
                      if (locked)
                        const Positioned(
                          top: 0,
                          right: 0,
                          child: SpecialBadge(locked: true),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppTokens.gapS),
                Text(
                  template.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                    color: active ? s.primary : s.onSurface,
                  ),
                ),
                Text(count,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 10, color: s.onSurfaceVariant)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
