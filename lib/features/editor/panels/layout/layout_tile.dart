import 'package:material_ui/material_ui.dart';

import '../../../../core/catalogue/models.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/strings.dart';
import '../../../../widgets/strip_thumb.dart';
import '../../../../widgets/ui/press_scale.dart';
import '../common/panel_badges.dart';
import '../common/panel_tile_bg.dart';

/// One layout carousel tile: dressed strip thumb, active ring, lock badge
/// and the photo-count caption.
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
    final orange = Theme.of(context).colorScheme.primary;
    final count = tr(
      context,
      'photosCount',
    ).replaceAll('{n}', '${template.slots.length}');
    return Semantics(
      label: '${template.name}, $count',
      button: true,
      child: PressScale(
        child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            AnimatedContainer(
              duration: AppTokens.motionFast,
              curve: Curves.easeOut,
              width: 76,
              height: 100,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: panelTileBg(context),
                borderRadius: BorderRadius.circular(16),
                border: active
                    ? Border.all(color: orange, width: 2)
                    : Border.all(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
              ),
              child: Stack(
                children: [
                  Center(child: StripThumb(template: template, width: 56)),
                  if (locked)
                    const Positioned(
                      top: 0,
                      right: 0,
                      child: SpecialBadge(locked: true),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              count,
              style: TextStyle(
                fontSize: 12,
                fontWeight: active ? FontWeight.w600 : FontWeight.normal,
                color: active
                    ? orange
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
