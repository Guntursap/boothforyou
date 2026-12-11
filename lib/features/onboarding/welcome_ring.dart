import 'package:material_ui/material_ui.dart';

import 'ring_art.dart';
import 'ribbon_stage.dart';

/// Pita strip: strip asli mengalir turun lalu berhenti, angka 12→total.
///
/// Kontrak saja; state ada di [RibbonStage]. Intro baru mulai setelah
/// [faces] dan artwork siap, jadi frame pertama sudah berisi strip final.
///
/// ```dart
/// Positioned.fill(
///   child: WelcomeRing(faces: ringFaces(catalogue), count: 104),
/// )
/// ```
class WelcomeRing extends StatelessWidget {
  /// Wajah kartu; kosong = intro ditahan.
  final List<RingFace> faces;

  /// Jumlah template katalog (counter, bukan jumlah kartu).
  final int count;

  /// `false` = langsung ring diam (test).
  final bool playIntro;

  /// `false` = tanpa idle drift (test).
  final bool animateDrift;

  /// Dipanggil setelah replay internal.
  final VoidCallback? onReplay;

  /// Pemantau progress intro (0..1) untuk koreografi UI luar.
  final ValueNotifier<double>? progressListen;

  const WelcomeRing({
    super.key,
    required this.faces,
    required this.count,
    this.playIntro = true,
    this.animateDrift = true,
    this.onReplay,
    this.progressListen,
  });

  @override
  Widget build(BuildContext context) => RibbonStage(
    faces: faces,
    count: count,
    playIntro: playIntro,
    animateDrift: animateDrift,
    onReplay: onReplay,
    progressListen: progressListen,
  );
}
