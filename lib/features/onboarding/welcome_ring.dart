import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../core/catalogue/models.dart';
import 'ring_art.dart';
import 'ring_geometry.dart';
import 'ring_view.dart';

/// Ring strip 3D ala RoamReel: helix → terowongan → flash → ring diam.
///
/// Controller + gestur saja; gambar ada di [RingView] / `RingPainter`.
/// Widget ini mengisi seluruh kotak yang diberikan (full-screen), jadi
/// kartu terpotong tepi layar seperti rujukan.
///
/// ```dart
/// Stack(children: [
///   Positioned.fill(child: WelcomeRing(templates: catalogue.templates)),
///   ...
/// ])
/// ```
class WelcomeRing extends StatefulWidget {
  final List<LayoutTemplate> templates;

  /// `false` = langsung ring diam (test).
  final bool playIntro;

  /// `false` = tanpa idle drift (test).
  final bool animateDrift;

  /// Dipanggil setelah replay internal; `null` = tap tidak berefek luar.
  final VoidCallback? onReplay;

  const WelcomeRing({
    super.key,
    required this.templates,
    this.playIntro = true,
    this.animateDrift = true,
    this.onReplay,
  });

  @override
  State<WelcomeRing> createState() => _WelcomeRingState();
}

class _WelcomeRingState extends State<WelcomeRing>
    with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 5200),
  );
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 12000),
  );
  List<ui.Image> _art = const [];
  double _yaw = 0;

  @override
  void initState() {
    super.initState();
    if (widget.playIntro) {
      _intro.forward();
      if (widget.animateDrift) _idle.repeat();
    } else {
      _intro.value = 1;
    }
    loadRingArt().then((images) {
      if (mounted && images.isNotEmpty) setState(() => _art = images);
    });
  }

  @override
  void dispose() {
    _idle.stop();
    _intro.dispose();
    _idle.dispose();
    super.dispose();
  }

  void _replay() {
    _intro.forward(from: 0);
    widget.onReplay?.call();
  }

  @override
  Widget build(BuildContext context) {
    final picked = ringPickedTemplates(widget.templates);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _replay,
      onPanUpdate: (d) => setState(() => _yaw += d.delta.dx * 0.012),
      onPanEnd: (d) =>
          setState(() => _yaw += d.velocity.pixelsPerSecond.dx * 0.0006),
      child: SizedBox.expand(
        child: AnimatedBuilder(
          animation: Listenable.merge([_intro, _idle]),
          builder: (context, _) => RingView(
            templates: picked,
            art: _art,
            progress: _intro.value,
            yaw: _yaw +
                (_idle.isAnimating
                    ? math.sin(_idle.value * 2 * math.pi) * 0.25
                    : 0),
            count: widget.templates.length,
          ),
        ),
      ),
    );
  }
}
