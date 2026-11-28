import 'package:flutter/material.dart';
import 'package:gal/gal.dart';

import '../../data/models/export_preset.dart';
import '../../l10n/strings.dart';

/// Export options bottom sheet mirroring the original:
/// warning when empty, FORMAT (JPG/PNG), UKURAN (4 sizes), Simpan.
/// Returns the chosen (format, sizeId), or null when dismissed.
Future<({String format, String sizeId})?> showExportOptions(
  BuildContext context, {
  required bool empty,
  required String format,
  required String sizeId,
  required int canvasLongest,
}) {
  return showModalBottomSheet<({String format, String sizeId})>(
    context: context,
    isScrollControlled: true,
    builder: (_) => SafeArea(
      child: _ExportOptionsSheet(
        empty: empty,
        format: format,
        sizeId: sizeId,
        canvasLongest: canvasLongest,
      ),
    ),
  );
}

class _ExportOptionsSheet extends StatefulWidget {
  final bool empty;
  final String format;
  final String sizeId;
  final int canvasLongest;

  const _ExportOptionsSheet({
    required this.empty,
    required this.format,
    required this.sizeId,
    required this.canvasLongest,
  });

  @override
  State<_ExportOptionsSheet> createState() => _ExportOptionsSheetState();
}

class _ExportOptionsSheetState extends State<_ExportOptionsSheet> {
  late String _format;
  late String _sizeId;

  @override
  void initState() {
    super.initState();
    _format = widget.format;
    _sizeId = widget.sizeId;
  }

  int _edge(String id) =>
      ExportPreset.resolve(id).edgeFor(widget.canvasLongest);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: scheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            tr(context, 'exportBtn'),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
          if (widget.empty) ...[
            const SizedBox(height: 8),
            Text(
              tr(context, 'fillFirst'),
              style: TextStyle(color: scheme.error),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            tr(context, 'formatTitle'),
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _FormatCard(
                title: 'JPG',
                sub: tr(context, 'formatJpgDesc'),
                selected: _format == 'jpg',
                onTap: () => setState(() => _format = 'jpg'),
              ),
              const SizedBox(width: 10),
              _FormatCard(
                title: 'PNG',
                sub: tr(context, 'formatPngDesc'),
                selected: _format == 'png',
                onTap: () => setState(() => _format = 'png'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            tr(context, 'sizeTitle'),
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.2,
            children: [
              _SizeCard(
                title: tr(context, 'sizeMedsos'),
                sub: '${_edge('medsos')} px',
                selected: _sizeId == 'medsos',
                onTap: () => setState(() => _sizeId = 'medsos'),
              ),
              _SizeCard(
                title: tr(context, 'sizeFull'),
                sub: '${_edge('full')} px',
                selected: _sizeId == 'full',
                onTap: () => setState(() => _sizeId = 'full'),
              ),
              _SizeCard(
                title: tr(context, 'sizeStrip'),
                sub: tr(context, 'sizeStripSub'),
                selected: _sizeId == 'strip',
                onTap: () => setState(() => _sizeId = 'strip'),
              ),
              _SizeCard(
                title: tr(context, 'sizePhoto'),
                sub: tr(context, 'sizePhotoSub'),
                selected: _sizeId == 'photo',
                onTap: () => setState(() => _sizeId = 'photo'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              icon: const Icon(Icons.save_alt_outlined),
              label: Text(tr(context, 'saveGallery')),
              onPressed: widget.empty
                  ? null
                  : () {
                      Navigator.pop(context, (
                        format: _format,
                        sizeId: _sizeId,
                      ));
                    },
            ),
          ),
        ],
      ),
    );
  }
}

class _FormatCard extends StatelessWidget {
  final String title;
  final String sub;
  final bool selected;
  final VoidCallback onTap;

  const _FormatCard({
    required this.title,
    required this.sub,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(
                sub,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SizeCard extends StatelessWidget {
  final String title;
  final String sub;
  final bool selected;
  final VoidCallback onTap;

  const _SizeCard({
    required this.title,
    required this.sub,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            Text(
              sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

/// Saves a rendered export file to the gallery, then shows the
/// success dialog. Returns true when saved.
Future<bool> saveExportToGallery(BuildContext context, String filePath) async {
  try {
    await Gal.putImage(filePath);
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr(context, 'saveFail'))));
    }
    return false;
  }
  if (context.mounted) {
    await showExportSuccessDialog(context);
  }
  return true;
}

Future<void> showExportSuccessDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
      title: Text(tr(context, 'savedTitle')),
      content: Text(
        tr(context, 'savedSub'),
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr(context, 'ok')),
        ),
      ],
    ),
  );
}
