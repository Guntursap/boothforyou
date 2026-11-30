import 'package:flutter/material.dart';

import '../../../core/catalogue/models.dart';
import 'common/panel_badges.dart';
import 'common/panel_tile_bg.dart';
import 'common/skin_thumb_mini.dart';

/// One carousel tile: dressed mini + name, with active ring and NEW star.
class SkinCarouselTile extends StatelessWidget {
  final LayoutTemplate layout;
  final SkinDef skin;
  final bool active;
  final String captionPreview;
  final Color? captionPreviewColor;
  final String catalogBase;
  final VoidCallback onTap;

  const SkinCarouselTile({
    super.key,
    required this.layout,
    required this.skin,
    required this.active,
    required this.captionPreview,
    required this.captionPreviewColor,
    required this.onTap,
    this.catalogBase = '',
  });

  @override
  Widget build(BuildContext context) {
    const orange = Color(0xFFF0A35E);
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            // Play parity: smaller tiles so panel fits + rows show.
            width: 80,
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
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SkinThumbMini(
                    layout: layout,
                    skin: skin,
                    w: 68,
                    h: 94,
                    captionText: captionPreview,
                    captionColor: captionPreviewColor,
                    catalogBase: catalogBase,
                  ),
                ),
                if (skin.isNew)
                  const Positioned(
                    top: 0,
                    right: 0,
                    child: NewStarBadge(),
                  ),
              ],
            ),
          ),
          SizedBox(
            width: 80,
            child: Text(
              skin.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: active ? FontWeight.w600 : FontWeight.normal,
                color: active
                    ? orange
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
