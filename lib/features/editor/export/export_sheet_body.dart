import 'package:material_ui/material_ui.dart';

import '../../../l10n/strings.dart';
import 'export_option_cards.dart';
import 'export_size_grid.dart';

/// Isi sheet export: handle, judul, peringatan kosong, format, ukuran,
/// tombol simpan. Tanpa state: pilihan dikelola pemanggil.
class ExportSheetBody extends StatelessWidget {
  final bool empty;
  final String format;
  final String sizeId;
  final int canvasLongest;
  final ValueChanged<String> onFormat;
  final ValueChanged<String> onSize;
  final VoidCallback onSave;

  const ExportSheetBody({
    super.key,
    required this.empty,
    required this.format,
    required this.sizeId,
    required this.canvasLongest,
    required this.onFormat,
    required this.onSize,
    required this.onSave,
  });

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
          if (empty) ...[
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
              ExportFormatCard(
                title: 'JPG',
                sub: tr(context, 'formatJpgDesc'),
                selected: format == 'jpg',
                onTap: () => onFormat('jpg'),
              ),
              const SizedBox(width: 10),
              ExportFormatCard(
                title: 'PNG',
                sub: tr(context, 'formatPngDesc'),
                selected: format == 'png',
                onTap: () => onFormat('png'),
              ),
              const SizedBox(width: 10),
              ExportFormatCard(
                title: 'WEBP',
                sub: tr(context, 'formatWebpDesc'),
                selected: format == 'webp',
                onTap: () => onFormat('webp'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            tr(context, 'sizeTitle'),
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          ExportSizeGrid(
            sizeId: sizeId,
            canvasLongest: canvasLongest,
            onSize: onSize,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              icon: const Icon(Icons.save_alt_outlined),
              label: Text(tr(context, 'saveGallery')),
              onPressed: empty ? null : onSave,
            ),
          ),
        ],
      ),
    );
  }
}
