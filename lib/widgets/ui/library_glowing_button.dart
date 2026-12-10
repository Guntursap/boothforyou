// Sumber: https://fluttercomponentlibrary.com/components/glowing-button
// Disalin 10 Desember 2026; diadaptasi ke token BoothForYou (gradasi
// primary → onPrimary, radius AppTokens.radiusCard, ukuran/teks dari tema
// FilledButton, label dari pemanggil, tanpa dependency tambahan).
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_tokens.dart';

/// CTA: `FilledButton` berlatar gradasi dengan glow yang menyala saat
/// ditekan, diadaptasi dari Glowing Button fluttercomponentlibrary.com.
///
/// Warna dari `colorScheme`; label, ikon (18 px + jarak 8), dan aksi milik
/// pemanggil. Ukuran dari `style` pemanggil (mis. `minimumSize`);
/// `borderRadius` mengatur sudut glow + tombol. `onPressed == null` = mati.
class LibraryGlowingButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final ButtonStyle? style;
  final BorderRadius? borderRadius;

  const LibraryGlowingButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.style,
    this.borderRadius,
  });

  @override
  State<LibraryGlowingButton> createState() => _LibraryGlowingButtonState();
}

class _LibraryGlowingButtonState extends State<LibraryGlowingButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = widget.onPressed != null;
    final glow = _pressed && enabled;
    final base =
        enabled ? scheme.primary : scheme.primary.withValues(alpha: 0.45);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 180);
    final radius =
        widget.borderRadius ?? BorderRadius.circular(AppTokens.radiusCard);
    return AnimatedScale(
      scale: glow && !reduceMotion ? 1.03 : 1,
      duration: duration,
      curve: Curves.easeOut,
      child: AnimatedContainer(
        duration: duration,
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            colors: [base, Color.lerp(base, scheme.onPrimary, 0.28)!],
          ),
          boxShadow: glow
              ? [
                  BoxShadow(
                    color: scheme.primary.withValues(alpha: 0.5),
                    spreadRadius: 3,
                    blurRadius: 22,
                  ),
                ]
              : const [],
        ),
        child: Listener(
          onPointerDown: (_) => _setPressed(true),
          onPointerUp: (_) => _setPressed(false),
          onPointerCancel: (_) => _setPressed(false),
          child: FilledButton(
            onPressed: widget.onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.transparent,
              shape: RoundedRectangleBorder(borderRadius: radius),
            ).merge(widget.style),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, size: 18),
                  const SizedBox(width: 8),
                ],
                Text(widget.label),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
