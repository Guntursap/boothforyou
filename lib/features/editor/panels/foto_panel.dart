import 'package:flutter/material.dart';

import '../../../l10n/strings.dart';

/// Foto panel: gallery/booth entry points when nothing is selected;
/// Ganti/Potong/Cermin/Reset/Hapus toolbar when a photo is selected
/// (mirroring the original).
class FotoPanel extends StatelessWidget {
  final int? selected;
  final bool canRemove;
  final VoidCallback onGallery;
  final VoidCallback onBooth;
  final VoidCallback? onReplace;
  final VoidCallback? onCrop;
  final VoidCallback? onMirror;
  final VoidCallback? onReset;
  final VoidCallback onRemove;

  const FotoPanel({
    super.key,
    required this.selected,
    required this.canRemove,
    required this.onGallery,
    required this.onBooth,
    this.onReplace,
    this.onCrop,
    this.onMirror,
    this.onReset,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final sel = selected;
    if (canRemove && sel != null) return _toolbar(context, sel);
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Text(
          sel == null
              ? tr(context, 'fotoHint')
              : tr(context, 'fotoHintSel').replaceAll('{n}', '${sel + 1}'),
          style: TextStyle(
              fontSize: 13,
              color:
                  Theme.of(context).colorScheme.onSurfaceVariant),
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
                icon: Icon(Icons.delete_outlined,
                    color: Theme.of(context).colorScheme.primary),
                onPressed: onRemove,
              ),
            ],
          ],
        ),
      ],
    );
  }
}
