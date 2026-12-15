import 'package:material_ui/material_ui.dart';

import '../../../core/catalogue/models.dart';
import 'skin_carousel_tile.dart';

/// Horizontal skin carousel (dressed minis) used by the Bingkai panel.
class SkinCarousel extends StatelessWidget {
  final List<SkinDef> skins;
  final String activeSkinId;
  final LayoutTemplate layout;
  final void Function(SkinDef) onPickSkin;
  final Set<String> lockedSkinIds;

  const SkinCarousel({
    super.key,
    required this.skins,
    required this.activeSkinId,
    required this.layout,
    required this.onPickSkin,
    this.lockedSkinIds = const {},
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 140,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
        itemCount: skins.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final s = skins[i];
          final active = s.id == activeSkinId;
          return Semantics(
            selected: active,
            button: true,
            label: s.name,
            child: SkinCarouselTile(
              layout: layout,
              skin: s,
              active: active,
              locked: lockedSkinIds.contains(s.id),
              onTap: () => onPickSkin(s),
            ),
          );
        },
      ),
    );
  }
}
