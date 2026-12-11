import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'ribbon_painter.dart';
import 'ring_art.dart';
import 'ring_counter.dart';
import 'ring_overlay.dart';

/// Kanvas pita + overlay teks. Murni: semua nilai datang dari parent
/// ([RibbonStage] yang memegang controller dan gestur).
class RibbonView extends StatelessWidget {
  final List<RingFace> faces;
  final List<ui.Image> art;
  final double progress;
  final double shift;
  final int count;

  const RibbonView({
    super.key,
    required this.faces,
    required this.art,
    required this.progress,
    required this.shift,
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
              painter: RibbonPainter(
                faces: faces,
                art: art,
                progress: progress,
                shift: shift,
                glow: scheme.primary,
              ),
            ),
          ),
          // Angka di belakang pita sudah tidak relevan; angka hitung
          // template tampil di bawah strip fokus.
          Positioned.fill(
            child: Align(
              alignment: const Alignment(0, -0.02),
              child: RingHelixCount(progress: progress, count: count),
            ),
          ),
          Positioned(
            bottom: 96,
            left: 0,
            right: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RingCounter(progress: progress, count: count),
                const SizedBox(height: 6),
                RingHint(progress: progress),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
