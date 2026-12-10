import 'package:material_ui/material_ui.dart';

import '../../../../l10n/strings.dart';

/// Foto panel empty/no-selection view: hint plus gallery/booth entries.
class FotoEntryView extends StatelessWidget {
  final int? selected;
  final bool canRemove;
  final VoidCallback onGallery;
  final VoidCallback onBooth;
  final VoidCallback onRemove;

  const FotoEntryView({
    super.key,
    required this.selected,
    required this.canRemove,
    required this.onGallery,
    required this.onBooth,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final sel = selected;
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Text(
          sel == null
              ? tr(context, 'fotoHint')
              : tr(context, 'fotoHintSel').replaceAll('{n}', '${sel + 1}'),
          style: TextStyle(
            fontSize: 13,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(tr(context, 'pickGallery')),
                onPressed: onGallery,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(tr(context, 'pickBooth')),
                onPressed: onBooth,
              ),
            ),
            if (canRemove) ...[
              const SizedBox(width: 8),
              IconButton(
                icon: Icon(
                  Icons.delete_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),
                onPressed: onRemove,
              ),
            ],
          ],
        ),
        // Toolbar terpilih memakai baris tombol yang 2px lebih tinggi;
        // spacer ini menyamakan total tinggi isi supaya tinggi panel tidak
        // berubah saat foto dipilih.
        const SizedBox(height: 2),
      ],
    );
  }
}
