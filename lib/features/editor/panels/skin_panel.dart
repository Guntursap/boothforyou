import 'package:flutter/material.dart';

import '../../../core/catalogue/models.dart';
import '../../../l10n/strings.dart';
import 'panel_widgets.dart';

/// Bingkai panel: skin carousel + Latar/Warna-tanggal overrides.
/// Semua opsi + seleksi dihitung caller (lihat `EditorController`);
/// panel hanya render + teruskan tap.
class SkinPanel extends StatelessWidget {
  final List<SkinDef> skins;
  final String activeSkinId;
  final LayoutTemplate layout;
  final List<Color> bgOptions;
  final Color? bgSelected;
  final List<Color> dateOptions;
  final Color? dateSelected;
  final String captionPreview;
  final Color? captionPreviewColor;
  final void Function(SkinDef) onPickSkin;
  final void Function(Color) onPickBackground;
  final void Function(Color) onPickCaptionColor;
  final String catalogBase;

  const SkinPanel({
    super.key,
    required this.skins,
    required this.activeSkinId,
    required this.layout,
    required this.bgOptions,
    required this.bgSelected,
    required this.dateOptions,
    required this.dateSelected,
    required this.captionPreview,
    required this.captionPreviewColor,
    required this.onPickSkin,
    required this.onPickBackground,
    required this.onPickCaptionColor,
    this.catalogBase = '',
  });

  @override
  Widget build(BuildContext context) {
    const orange = Color(0xFFF0A35E);
    return ListView(
      padding: const EdgeInsets.only(bottom: 12),
      children: [
        SizedBox(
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
                child: InkWell(
                onTap: () => onPickSkin(s),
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
                                color: Theme.of(
                                  context,
                                ).colorScheme.outlineVariant,
                              ),
                      ),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: SkinThumbMini(
                              layout: layout,
                              skin: s,
                              w: 68,
                              h: 94,
                              captionText: captionPreview,
                              captionColor: captionPreviewColor,
                              catalogBase: catalogBase,
                            ),
                          ),
                          if (s.isNew)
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
                        s.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: active
                              ? FontWeight.w600
                              : FontWeight.normal,
                          color: active
                              ? orange
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                ),
              );
            },
          ),
        ),
        ColorSectionRow(
          title: tr(context, 'bgTitle'),
          colors: bgOptions,
          selected: bgSelected,
          onPick: onPickBackground,
        ),
        if (layout.caption != null)
          ColorSectionRow(
            title: tr(context, 'dateColorTitle'),
            colors: dateOptions,
            selected: dateSelected,
            onPick: onPickCaptionColor,
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              child: Text(
                captionPreview,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                  color: captionPreviewColor,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
