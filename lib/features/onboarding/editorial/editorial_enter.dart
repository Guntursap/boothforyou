import 'package:material_ui/material_ui.dart';

/// Animasi masuk satu kali saat halaman jadi aktif: geser + fade.
///
/// Implicit animation (tanpa controller/repeat) supaya tidak ada frame
/// terus-menerus dan `flutter test` tidak menggantung.
class EditorialEnter extends StatelessWidget {
  final bool active;
  final Offset offset;
  final Duration delay;
  final Widget child;

  const EditorialEnter({
    super.key,
    required this.active,
    this.offset = const Offset(0, 0.05),
    this.delay = Duration.zero,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final slideMs = 520 + delay.inMilliseconds;
    final fadeMs = 420 + delay.inMilliseconds;
    return AnimatedSlide(
      offset: active ? Offset.zero : offset,
      duration: Duration(milliseconds: slideMs),
      curve: Interval(
        delay.inMilliseconds / slideMs,
        1.0,
        curve: Curves.easeOutCubic,
      ),
      child: AnimatedOpacity(
        opacity: active ? 1 : 0,
        duration: Duration(milliseconds: fadeMs),
        curve: Interval(
          delay.inMilliseconds / fadeMs,
          1.0,
          curve: Curves.easeOut,
        ),
        child: child,
      ),
    );
  }
}
