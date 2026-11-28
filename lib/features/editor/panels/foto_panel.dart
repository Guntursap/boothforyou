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
      ],
    );
  }

  Widget _toolbar(BuildContext context, int sel) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Text(
          tr(context, 'fotoHintSel').replaceAll('{n}', '${sel + 1}'),
          style: TextStyle(
            fontSize: 13,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _ToolButton(
              icon: Icons.photo_library_outlined,
              label: tr(context, 'replace'),
              onPressed: onReplace,
            ),
            _ToolButton(
              icon: Icons.crop_outlined,
              label: tr(context, 'cropPhoto'),
              onPressed: onCrop,
            ),
            _ToolButton(
              icon: Icons.flip_outlined,
              label: tr(context, 'mirror'),
              onPressed: onMirror,
            ),
            _ToolButton(
              icon: Icons.restart_alt_outlined,
              label: tr(context, 'reset'),
              onPressed: onReset,
            ),
            _ToolButton(
              icon: Icons.delete_outlined,
              label: tr(context, 'delete'),
              onPressed: onRemove,
            ),
          ],
        ),
      ],
    );
  }
}

class _ToolButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  const _ToolButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 11, color: color)),
          ],
        ),
      ),
    );
  }
}
