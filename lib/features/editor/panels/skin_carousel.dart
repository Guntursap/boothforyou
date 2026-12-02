import 'package:flutter/material.dart';

import '../../../core/catalogue/models.dart';
import 'skin_carousel_tile.dart';

/// Horizontal skin carousel (dressed minis) used by the Bingkai panel.
class SkinCarousel extends StatelessWidget {
  final List<SkinDef> skins;
  final String activeSkinId;
  final LayoutTemplate layout;
  final String captionPreview;
  final Color? captionPreviewColor;
  final String catalogBase;
  final void Function(SkinDef) onPickSkin;

  const SkinCarousel({
    super.key,
    required this.skins,
    required this.activeSkinId,
    required this.layout,
    required this.captionPreview,
    required this.captionPreviewColor,
    required this.onPickSkin,
    this.catalogBase = '',
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 144,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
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
              captionPreview: captionPreview,
              captionPreviewColor: captionPreviewColor,
              catalogBase: catalogBase,
              onTap: () => onPickSkin(s),
            ),
          );
        },
      ),
    );
  }
}
