import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Dua controller intro: `_intro` (helix → mendarat, 5200 ms) dan `_idle`
/// (drift pelan, 12000 ms). Controller dipisah dari widget supaya
/// `welcome_ring.dart` tinggal view + gestur.
class RingIntro {
  RingIntro(TickerProvider vsync)
      : _intro = AnimationController(
          vsync: vsync,
          duration: const Duration(milliseconds: 5200),
        ),
        _idle = AnimationController(
          vsync: vsync,
          duration: const Duration(milliseconds: 12000),
        );

  final AnimationController _intro;
  final AnimationController _idle;

  Listenable get listenable => Listenable.merge([_intro, _idle]);
  double get progress => _intro.value;

  /// Drift halus (radian) selama idle; 0 kalau drift dimatikan.
  double get drift =>
      _idle.isAnimating ? math.sin(_idle.value * 2 * math.pi) * 0.25 : 0;

  bool get isAnimating => _intro.isAnimating;

  /// Pantau progress intro (koreografi UI luar).
  void listenOn(VoidCallback cb) => _intro.addListener(cb);

  void start({required bool drift}) {
    _intro.forward(from: 0);
    if (drift) _idle.repeat();
  }

  void still() => _intro.value = 1;

  /// Replay selalu mengulang intro penuh dari helix.
  void replay() => _intro.forward(from: 0);

  void dispose() {
    _idle.stop();
    _intro.dispose();
    _idle.dispose();
  }
}
