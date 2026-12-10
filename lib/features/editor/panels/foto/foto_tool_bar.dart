import 'package:material_ui/material_ui.dart';

import '../../../../l10n/strings.dart';
import 'foto_tool_button.dart';

/// Selected-photo toolbar: Ganti/Potong/Cermin/Reset/Hapus.
class FotoToolBar extends StatelessWidget {
  final int selected;
  final VoidCallback? onReplace;
  final VoidCallback? onCrop;
  final VoidCallback? onMirror;
  final VoidCallback? onReset;
  final VoidCallback onRemove;

  const FotoToolBar({
    super.key,
    required this.selected,
    required this.onReplace,
    required this.onCrop,
    required this.onMirror,
    required this.onReset,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Text(
          tr(context, 'fotoHintSel').replaceAll('{n}', '${selected + 1}'),
          style: TextStyle(
            fontSize: 13,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            FotoToolButton(
              icon: Icons.photo_library_outlined,
              label: tr(context, 'replace'),
              onPressed: onReplace,
            ),
            FotoToolButton(
              icon: Icons.crop_outlined,
              label: tr(context, 'cropPhoto'),
              onPressed: onCrop,
            ),
            FotoToolButton(
              icon: Icons.flip_outlined,
              label: tr(context, 'mirror'),
              onPressed: onMirror,
            ),
            FotoToolButton(
              icon: Icons.restart_alt_outlined,
              label: tr(context, 'reset'),
              onPressed: onReset,
            ),
            FotoToolButton(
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
