// Sumber: https://fluttercomponentlibrary.com/components/glowing-button
import 'package:material_ui/material_ui.dart';

import 'library_glowing_button.dart';

/// Pill glow 56 px untuk slot `Scaffold.floatingActionButton`.
/// Label/ikon/aksi dari pemanggil; posisi dan margin 16 diatur Scaffold.
class LibraryGlowingFab extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  const LibraryGlowingFab({
    super.key,
    required this.label,
    required this.icon,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return LibraryGlowingButton(
      label: label,
      icon: icon,
      onPressed: onPressed,
      borderRadius: BorderRadius.circular(28),
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 56),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
    );
  }
}
