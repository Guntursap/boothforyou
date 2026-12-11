import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../core/catalogue/models.dart';
import 'ring_counter.dart';
import 'ring_painter.dart';

/// Kanvas ring + counter, murni: semua nilai datang dari parent
/// ([WelcomeRing] yang memegang controller dan gestur).
class RingView extends StatelessWidget {
  final List<LayoutTemplate> templates;
  final List<ui.Image> art;
  final double progress;
  final double yaw;
  final int count;

  const RingView({
    super.key,
    required this.templates,
    required this.art,
    required this.progress,
    required this.yaw,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return RepaintBoundary(
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: RingPainter(
                templates: templates,
                art: art,
                progress: progress,
                yaw: yaw,
                glow: scheme.primary,
                accent: scheme.onSurfaceVariant,
              ),
            ),
          ),
          Positioned(
            bottom: 120,
            left: 0,
            right: 0,
            child: RingCounter(progress: progress, count: count),
          ),
        ],
      ),
    );
  }
}
