import 'package:material_ui/material_ui.dart';

/// Animasi masuk satu kali saat halaman jadi aktif: geser + fade.
///
/// Implicit animation (tanpa controller/repeat) supaya tidak ada frame
/// terus-menerus dan `flutter test` tidak menggantung.
class EditorialEnter extends StatelessWidget {
  final bool active;
  final Offset offset;
  final Widget child;

  const EditorialEnter({
    super.key,
    required this.active,
    this.offset = const Offset(0, 0.05),
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSlide(
      offset: active ? Offset.zero : offset,
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      child: AnimatedOpacity(
        opacity: active ? 1 : 0,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOut,
        child: child,
      ),
    );
  }
}
