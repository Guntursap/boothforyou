import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Gradient surface → transparan di tepi layar; tidak menangkap sentuhan.
class WelcomeScrim extends StatelessWidget {
  final Alignment alignment;
  final Color color;

  const WelcomeScrim({
    super.key,
    required this.alignment,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final top = alignment == Alignment.topCenter;
    return Positioned(
      top: top ? 0 : null,
      bottom: top ? null : 0,
      left: 0,
      right: 0,
      height: top ? 200 : 160,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: top ? Alignment.topCenter : Alignment.bottomCenter,
              end: top ? Alignment.bottomCenter : Alignment.topCenter,
              colors: [color, color.withValues(alpha: 0)],
            ),
          ),
        ),
      ),
    );
  }
}

/// Latar radial glow brand di belakang animasi.
class WelcomeBackdrop extends StatelessWidget {
  final Color color;

  const WelcomeBackdrop({super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.3),
          radius: 0.9,
          colors: [color.withValues(alpha: 0.10), Colors.transparent],
        ),
      ),
    );
  }
}

/// Dua scrim atas/bawah yang hanya terlihat saat ring mendarat.
class WelcomeScrimLayer extends StatelessWidget {
  final ValueListenable<double> progress;
  final Color color;

  const WelcomeScrimLayer({
    super.key,
    required this.progress,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: progress,
      builder: (context, p, _) {
        final ui = ((p - 0.85) / 0.12).clamp(0.0, 1.0);
        return IgnorePointer(
          ignoring: ui == 0,
          child: Opacity(
            opacity: ui,
            child: Stack(
              children: [
                WelcomeScrim(alignment: Alignment.topCenter, color: color),
                WelcomeScrim(alignment: Alignment.bottomCenter, color: color),
              ],
            ),
          ),
        );
      },
    );
  }
}
