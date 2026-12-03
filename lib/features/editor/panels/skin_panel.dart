import 'package:flutter/material.dart';

import '../../../core/catalogue/models.dart';
import '../../../l10n/strings.dart';
import 'common/caption_swatch_preview.dart';
import 'common/color_section_row.dart';
import 'skin_carousel.dart';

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

  /// Pill background of the active skin (`plate.color`); legacy skins ship
  /// no plate and fall back to white.
  Color? _plateColor() {
    for (final s in skins) {
      if (s.id != activeSkinId) continue;
      final plate = s.raw['plate'];
      final value = plate is Map ? plate['color'] : null;
      return value is String ? parseHex(value) : null;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 12),
      children: [
        SkinCarousel(
          skins: skins,
          activeSkinId: activeSkinId,
          layout: layout,
          onPickSkin: onPickSkin,
          catalogBase: catalogBase,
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
            trailing: CaptionSwatchPreview(
              text: captionPreview,
              color: captionPreviewColor,
              plateColor: _plateColor(),
            ),
          ),
      ],
    );
  }
}
