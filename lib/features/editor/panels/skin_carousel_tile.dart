import 'package:material_ui/material_ui.dart';

import '../../../core/catalogue/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../widgets/ui/press_scale.dart';
import 'common/panel_badges.dart';
import 'common/skin_thumb_mini.dart';

/// One Bingkai carousel item: the skin rendered on the current layout inside
/// a dark tile, name below, green ring when active.
class SkinCarouselTile extends StatelessWidget {
  final LayoutTemplate layout;
  final SkinDef skin;
  final bool active;
  final bool locked;
  final VoidCallback onTap;

  /// Ring tile aktif, terukur di panel original.
  static const green = Color(0xFF4FB37A);

  /// Tile 74x92 dp dengan inset gelap 2 dp (bukan bg panel), terukur.
  static const tileW = 74.0;
  static const tileH = 92.0;

  const SkinCarouselTile({
    super.key,
    required this.layout,
    required this.skin,
    required this.active,
    this.locked = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: InkWell(
      onTap: onTap,
      child: SizedBox(
        width: tileW,
        child: Column(
          children: [
            SizedBox(
              width: tileW,
              height: tileH,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: AppTokens.motionFast,
                    curve: Curves.easeOut,
                    width: tileW,
                    height: tileH,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF090708),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(7),
                      child: SkinThumbMini(
                        layout: layout,
                        skin: skin,
                      ),
                    ),
                  ),
                  if (active)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: AnimatedContainer(
                          duration: AppTokens.motionFast,
                          curve: Curves.easeOut,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: green, width: 2),
                          ),
                        ),
                      ),
                    ),
                  if (skin.isRemote)
                    const Positioned(
                      top: 0,
                      left: 0,
                      child: RemoteBadge(),
                    ),
                  if (locked)
                    const Positioned(
                      top: 0,
                      right: 0,
                      child: SpecialBadge(locked: true),
                    )
                  else if (skin.isNew)
                    const Positioned(
                      top: 0,
                      right: 0,
                      child: NewStarBadge(),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              skin.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: AppTokens.fontMeta,
                fontWeight: active ? FontWeight.w600 : FontWeight.normal,
                color: active
                    ? green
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
