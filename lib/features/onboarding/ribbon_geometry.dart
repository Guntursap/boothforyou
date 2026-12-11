import 'dart:math' as math;

/// Fase welcome: pita strip mengalir turun, lalu berhenti di ring pita.
///
/// Tidak ada proyeksi 4×4 di sini: kartu cukup translasi + rotasi + skala,
/// jadi tidak ada risiko `w < 1` (kartu membesar) seperti versi 3D.
typedef RibbonPhase = ({
  /// Geseran pita (makin besar = makin jauh mengalir).
  double flow,
  /// 0 = strip belum masuk, 1 = semua strip sudah di pita.
  double entered,
  /// Kilau putih saat peralihan abu-abu → warna.
  double flash,
  /// 0 = hitam-putih, 1 = warna penuh.
  double saturation,
});

RibbonPhase ribbonPhase(double p) {
  final v = p.clamp(0.0, 1.0);
  return (
    // Mengalir cepat di intro, melambat setelah strip mendarat.
    flow: 0.35 + v * 2.4,
    entered: ((v - 0.04) / 0.46).clamp(0.0, 1.0),
    flash: v > 0.60 && v < 0.70
        ? math.sin((v - 0.60) / 0.10 * math.pi)
        : 0.0,
    saturation: v < 0.64 ? 0.0 : 1.0,
  );
}

/// Satu strip di pita. [x]/[y] relatif ke pusat kotak, [-1..1] = tepi.
typedef RibbonSlot = ({
  double x,
  double y,
  double scale,
  double rotation,
  double dim,
  double order,
});

/// Posisi [n] strip pada pita. Strip paling besar ada di [focusY]
/// (sedikit di atas tengah), sisanya mengecil dan meredup ke atas/bawah.
List<RibbonSlot> ribbonSlots({
  required int n,
  required RibbonPhase ph,
  required double indexShift,
  double focusY = -0.06,
}) {
  if (n <= 0) return const [];
  return [
    for (var i = 0; i < n; i++)
      () {
        // s = posisi sepanjang pita (0 atas, 1 bawah), mengalir terus.
        final raw = (i / n) + ph.flow * 0.16 + indexShift;
        final s = raw - raw.floorToDouble();
        // Pita: turun dari atas layar ke bawah.
        final y = -0.78 + s * 1.72;
        // Kurva S tipis ke kiri/kanan.
        final wobble = math.sin(s * math.pi * 2.2);
        final x = wobble * 0.20;
        // Fokus: strip di sekitar focusY paling besar.
        final d = (y - focusY).abs();
        final near = math.exp(-(d * d) / 0.055);
        final scale = 0.30 + 0.42 * near;
        // Masuk dari atas satu per satu.
        final enter = ((ph.entered * n) - i).clamp(0.0, 1.0);
        return (
          x: x * scale,
          y: y - (1 - enter) * 0.9,
          scale: scale * (0.75 + 0.25 * enter),
          rotation: wobble * 0.22 + (s - 0.5) * 0.10,
          dim: (1 - near).clamp(0.0, 1.0),
          order: scale,
        );
      }(),
  ];
}

/// Matriks ColorFilter abu-abu (0) → warna penuh (1).
List<double> ribbonSaturationMatrix(double saturation) {
  const gray = <double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, 1, 0,
  ];
  final t = 1 - saturation.clamp(0.0, 1.0);
  return [
    for (var i = 0; i < 20; i++)
      (i % 5 == i ~/ 5 ? 1.0 : 0.0) +
          (gray[i] - (i % 5 == i ~/ 5 ? 1.0 : 0.0)) * t,
  ];
}
