import 'package:material_ui/material_ui.dart';

import 'foto/foto_entry_view.dart';
import 'foto/foto_tool_bar.dart';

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
    if (canRemove && sel != null) {
      return FotoToolBar(
        selected: sel,
        onReplace: onReplace,
        onCrop: onCrop,
        onMirror: onMirror,
        onReset: onReset,
        onRemove: onRemove,
      );
    }
    return FotoEntryView(
      selected: sel,
      canRemove: canRemove,
      onGallery: onGallery,
      onBooth: onBooth,
      onRemove: onRemove,
    );
  }
}
