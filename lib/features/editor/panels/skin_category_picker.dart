import 'package:material_ui/material_ui.dart';

import '../../../core/catalogue/catalogue_repository.dart';
import '../../../core/catalogue/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/strings.dart';
import 'common/skin_thumb_mini.dart';
import 'skin_category_sheet.dart';
import 'skin_theme_label.dart';

/// Tombol kategori skin di panel Bingkai: satu tombol ringkas yang membuka
/// sheet berisi semua theme + jumlah skin-nya. Stateless: pilihan + hitungan
/// datang dari caller (`EditorPanelHost`).
class SkinCategoryPicker extends StatelessWidget {
  /// Id theme, `'all'` di posisi 0.
  final List<String> themes;

  /// Jumlah skin per id theme, termasuk `'all'`.
  final Map<String, int> counts;

  /// Jumlah skin unduhan; 0 = baris filter unduhan tidak ditampilkan.
  final int remoteCount;
  final String selected;

  /// Skin aktif untuk mini thumb di tombol; null = ikon kategori.
  final SkinDef? activeSkin;
  final LayoutTemplate layout;
  final ValueChanged<String> onPick;

  const SkinCategoryPicker({
    super.key,
    required this.themes,
    required this.counts,
    required this.remoteCount,
    required this.selected,
    required this.activeSkin,
    required this.layout,
    required this.onPick,
  });

  String _label(BuildContext context, String id) => switch (id) {
        'all' => tr(context, 'all'),
        downloadedSkinFilterId => tr(context, 'skinDownloads'),
        _ => skinThemeLabel(id),
      };

  Future<void> _open(BuildContext context) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => SkinCategorySheet(
        themes: themes,
        counts: counts,
        remoteCount: remoteCount,
        selected: selected,
      ),
    );
    if (picked != null) onPick(picked);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final skin = activeSkin;
    return SizedBox(
      width: double.infinity,
      height: 44,
      child: OutlinedButton(
        key: const ValueKey('skinCategoryButton'),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          side: BorderSide(color: scheme.outline),
          shape: const StadiumBorder(),
          foregroundColor: scheme.onSurface,
        ),
        onPressed: () => _open(context),
        child: Row(
          children: [
            if (skin != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SkinThumbMini(layout: layout, skin: skin, w: 26, h: 26),
              )
            else
              Icon(
                Icons.category_outlined,
                size: 18,
                color: scheme.onSurfaceVariant,
              ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _label(context, selected),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: AppTokens.fontBody,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              '${selected == downloadedSkinFilterId ? remoteCount : counts[selected] ?? 0}',
              style: TextStyle(
                  fontSize: AppTokens.fontMeta,
                  color: scheme.onSurfaceVariant),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down,
              size: 20,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
