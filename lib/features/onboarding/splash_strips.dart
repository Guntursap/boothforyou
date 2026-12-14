import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';


/// Lima strip film mini yang melayang naik-turun pelan di splash.
/// Satu [progress] dipakai bersama; fase beda per indeks.
class SplashStrips extends StatelessWidget {
  const SplashStrips({super.key, required this.progress});

  final Animation<double> progress;

  static const _spots = [
    (0.12, 0.18, -0.4),
    (0.78, 0.12, 0.35),
    (0.08, 0.62, 0.3),
    (0.85, 0.58, -0.3),
    (0.68, 0.82, 0.45),
  ];

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Positioned.fill(
      child: AnimatedBuilder(
        animation: progress,
        builder: (context, child) => Stack(
          children: [
            for (var i = 0; i < _spots.length; i++)
              Positioned(
                left: size.width * _spots[i].$1,
                top:
                    size.height * _spots[i].$2 +
                    math.sin((progress.value + i * 0.23) * 2 * math.pi) * 10,
                child: Transform.rotate(
                  angle: _spots[i].$3,
                  child: const _MiniStrip(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Strip film mini: badan aksen tema + 3 kotak latar.
class _MiniStrip extends StatelessWidget {
  const _MiniStrip();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 30,
      height: 46,
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(7),
      ),
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var k = 0; k < 3; k++)
            Container(
              height: 9,
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    );
  }
}
