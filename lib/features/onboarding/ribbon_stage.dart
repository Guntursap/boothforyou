import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'ribbon_view.dart';
import 'ring_art.dart';
import 'ring_gesture.dart';
import 'ring_intro.dart';

/// State pita: controller intro, muat artwork, gestur geser.
class RibbonStage extends StatefulWidget {
  final List<RingFace> faces;
  final int count;
  final bool playIntro;
  final bool animateDrift;
  final VoidCallback? onReplay;
  final ValueNotifier<double>? progressListen;

  const RibbonStage({
    super.key,
    required this.faces,
    required this.count,
    required this.playIntro,
    required this.animateDrift,
    this.onReplay,
    this.progressListen,
  });

  @override
  State<RibbonStage> createState() => _RibbonStageState();
}

class _RibbonStageState extends State<RibbonStage>
    with TickerProviderStateMixin {
  late final RingIntro _intro = RingIntro(this)..listenOn(_publish);
  final _art = RingArtCache();
  bool _started = false;
  double _shift = 0;
  Timer? _fallback;

  @override
  void initState() {
    super.initState();
    if (!widget.playIntro) _intro.still();
    _art.load(() {
      if (!mounted) return;
      _fallback?.cancel();
      setState(() {});
      _maybeStart();
    });
    // Decode aset bisa macet (web/test): jangan tahan intro selamanya.
    _fallback = Timer(const Duration(milliseconds: 800), () {
      if (_art.ready) return;
      _art.ready = true;
      _maybeStart();
    });
    _maybeStart();
  }

  /// Intro baru jalan setelah strip DAN artwork siap.
  void _maybeStart() {
    if (!widget.playIntro || _started || !_art.ready) return;
    if (widget.faces.isEmpty) return;
    _started = true;
    _intro.start(drift: widget.animateDrift);
  }

  @override
  void didUpdateWidget(covariant RibbonStage old) {
    super.didUpdateWidget(old);
    _maybeStart();
  }

  void _publish() => widget.progressListen?.value = _intro.progress;

  @override
  void dispose() {
    _fallback?.cancel();
    _intro.dispose();
    super.dispose();
  }

  void _replay() {
    if (widget.faces.isEmpty) return;
    _intro.replay();
    widget.onReplay?.call();
  }

  @override
  Widget build(BuildContext context) {
    return RingGesture(
      onTap: _replay,
      // Geser vertikal: pita naik/turun. Horizontal tetap diterima.
      onDrag: (dx) => setState(() => _shift += dx * 0.0012),
      onFling: (vx) => setState(() => _shift += vx * 0.00008),
      child: SizedBox.expand(
        child: AnimatedBuilder(
          animation: _intro.listenable,
          builder: (context, _) => RibbonView(
            faces: widget.faces,
            art: _art.images,
            progress: _intro.progress,
            shift: _shift + _intro.drift * 0.02,
            count: widget.count,
          ),
        ),
      ),
    );
  }
}
