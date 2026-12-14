// Sumber: https://fluttercomponentlibrary.com/components/animated-shadow-button
// Disalin 9 Desember 2026; diadaptasi ke token BoothForYou (dua warna
// colorScheme, pill 36 px, label/ikon dari pemanggil, tanpa dependency lain).
import 'dart:math' as math;

import 'package:control_style/control_style.dart';
import 'package:material_ui/material_ui.dart';

/// Tombol aksi editor: pill 36 px dengan bayangan gradasi dua warna tema yang
/// berputar pelan (3 detik), diadaptasi dari Animated Shadow Button
/// fluttercomponentlibrary.com. Label/ikon/perilaku milik pemanggil.
class LibraryAnimatedShadowButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final bool busy;
  final VoidCallback? onPressed;

  const LibraryAnimatedShadowButton({
    super.key,
    required this.label,
    required this.icon,
    this.busy = false,
    this.onPressed,
  });

  @override State<LibraryAnimatedShadowButton> createState() => _LibraryAnimatedShadowButtonState();
}

class _LibraryAnimatedShadowButtonState
    extends State<LibraryAnimatedShadowButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin =
      AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final active = widget.onPressed != null && !widget.busy;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _spin,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.busy)
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: scheme.onPrimary,
                ),
              )
            else
              Icon(widget.icon, size: 20),
            const SizedBox(width: 8),
            Text(widget.label),
          ],
        ),
        builder: (context, child) => TextButton(
          onPressed: active ? widget.onPressed : null,
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            backgroundColor: scheme.primary,
            foregroundColor: scheme.onPrimary,
            disabledBackgroundColor: scheme.primary.withValues(alpha: 0.55),
            disabledForegroundColor: scheme.onPrimary,
            textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            shape: DecoratedOutlinedBorder(
              child: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              shadow: [
                GradientShadow(
                  gradient: LinearGradient(
                    colors: [
                      scheme.primary,
                      scheme.onPrimary.withValues(alpha: 0.55),
                    ],
                    transform: GradientRotation(_spin.value * 2 * math.pi),
                  ),
                  offset: const Offset(0, 3),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
          child: child!,
        ),
      ),
    );
  }
}
