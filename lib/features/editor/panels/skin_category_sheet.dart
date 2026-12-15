import 'package:material_ui/material_ui.dart';

import '../../../core/catalogue/catalogue_repository.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/strings.dart';
import 'skin_theme_label.dart';

/// Isi sheet kategori Bingkai: judul + filter unduhan (bila ada skin API) +
/// satu baris per theme (radio, label, jumlah). Baris diketuk ->
/// `Navigator.pop` dengan id theme. Sheet dibuka dengan baris terpilih di
/// tengah layar supaya pilihan sekarang langsung terlihat.
class SkinCategorySheet extends StatefulWidget {
  final List<String> themes;
  final Map<String, int> counts;
  final int remoteCount;
  final String selected;

  const SkinCategorySheet({
    super.key,
    required this.themes,
    required this.counts,
    required this.remoteCount,
    required this.selected,
  });

  @override
  State<SkinCategorySheet> createState() => _SkinCategorySheetState();
}

class _SkinCategorySheetState extends State<SkinCategorySheet> {
  final _selectedKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _selectedKey.currentContext;
      if (ctx != null) Scrollable.ensureVisible(ctx, alignment: 0.5);
    });
  }

  Widget _row(String id, int count) {
    final row = _CategoryRow(
      id: id,
      count: count,
      selected: id == widget.selected,
    );
    return id == widget.selected
        ? KeyedSubtree(key: _selectedKey, child: row)
        : row;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.6,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      tr(context, 'skinCategoryTitle'),
                      style: const TextStyle(
                        fontSize: AppTokens.fontSection,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('skinCategoryClose'),
                    onPressed: () => Navigator.pop(context),
                    tooltip: MaterialLocalizations.of(context)
                        .modalBarrierDismissLabel,
                    icon: const Icon(Icons.close, size: 22),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.remoteCount > 0) ...[
                      _row(downloadedSkinFilterId, widget.remoteCount),
                      Divider(height: 17, color: scheme.outlineVariant),
                    ],
                    for (final id in widget.themes)
                      _row(id, widget.counts[id] ?? 0),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Satu baris kategori; tap menutup sheet dengan id theme.
class _CategoryRow extends StatelessWidget {
  final String id;
  final int count;
  final bool selected;

  const _CategoryRow({
    required this.id,
    required this.count,
    required this.selected,
  });

  String _label(BuildContext context) => switch (id) {
        'all' => tr(context, 'all'),
        downloadedSkinFilterId => tr(context, 'skinDownloads'),
        _ => skinThemeLabel(id),
      };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isRemoteFilter = id == downloadedSkinFilterId;
    return InkWell(
      key: ValueKey('skinCategoryRow_$id'),
      onTap: () => Navigator.pop(context, id),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 48,
        margin: const EdgeInsets.symmetric(vertical: 1),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: selected
            ? BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              )
            : null,
        child: Row(
          children: [
            Icon(
              isRemoteFilter
                  ? Icons.cloud_download_outlined
                  : selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
              size: 20,
              color: selected ? scheme.primary : scheme.outline,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _label(context),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: AppTokens.fontBody,
                  fontWeight: FontWeight.w600,
                  color: selected ? scheme.primary : scheme.onSurface,
                ),
              ),
            ),
            Text(
              '$count',
              style: TextStyle(
                  fontSize: AppTokens.fontMeta,
                  color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
