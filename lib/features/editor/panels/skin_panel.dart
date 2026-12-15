import 'package:material_ui/material_ui.dart';

import '../../../core/catalogue/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/strings.dart';
import 'common/caption_swatch_preview.dart';
import 'common/color_section_row.dart';
import 'skin_carousel.dart';
import 'skin_category_picker.dart';

/// Bingkai panel: tombol kategori (theme) + sheet + skin carousel +
/// Latar/Warna-tanggal overrides. Semua opsi + seleksi dihitung caller
/// (lihat `EditorController` dan `EditorPanelHost`); panel hanya render +
/// teruskan tap.
class SkinPanel extends StatelessWidget {
  final List<SkinDef> skins;

  /// Id theme untuk tombol kategori, `'all'` di posisi 0.
  final List<String> themes;

  /// Jumlah skin per id theme, termasuk `'all'`.
  final Map<String, int> themeCounts;

  /// Jumlah skin unduhan (API); 0 = baris filter unduhan disembunyikan.
  final int remoteCount;
  final String selectedTheme;
  final ValueChanged<String> onPickTheme;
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
  final Set<String> lockedSkinIds;

  const SkinPanel({
    super.key,
    required this.skins,
    required this.themes,
    required this.themeCounts,
    required this.remoteCount,
    required this.selectedTheme,
    required this.onPickTheme,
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
    this.lockedSkinIds = const {},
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
    SkinDef? activeSkin;
    for (final s in skins) {
      if (s.id == activeSkinId) {
        activeSkin = s;
        break;
      }
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 12),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: SkinCategoryPicker(
            themes: themes,
            counts: themeCounts,
            remoteCount: remoteCount,
            selected: selectedTheme,
            activeSkin: activeSkin,
            layout: layout,
            onPick: onPickTheme,
          ),
        ),
        AnimatedSwitcher(
          duration: AppTokens.motionBase,
          child: SkinCarousel(
            key: ValueKey(selectedTheme),
            skins: skins,
            activeSkinId: activeSkinId,
            layout: layout,
            onPickSkin: onPickSkin,
            lockedSkinIds: lockedSkinIds,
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
