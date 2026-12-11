import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/catalogue/models.dart';

/// Matriks kamera: perspektif + tilt + geser masuk terowongan.
Matrix4 ringCamera({
  required double tilt,
  required double cameraZ,
  required double lift,
}) =>
    Matrix4.identity()
      ..setEntry(3, 2, 0.0016)
      ..rotateX(tilt)
      ..translateByDouble(0.0, -lift, cameraZ, 1.0);

/// Matriks satu kartu di lingkaran: putar Y, geser ke radius, hadapkan
/// ke kamera.
Matrix4 ringCardMatrix({
  required double angle,
  required double y,
  required double radius,
}) =>
    Matrix4.identity()
      ..rotateY(angle)
      ..translateByDouble(0.0, y, radius, 1.0)
      ..rotateY(math.pi);

/// Jarak kamera (z) titik tengah kartu; kecil = jauh. Dipakai depth sort.
double ringDepth(Matrix4 camera, Matrix4 card) =>
    camera.multiplied(card).storage[14];

/// Matriks ColorFilter dari abu-abu (0) ke warna penuh (1).
List<double> ringSaturationMatrix(double saturation) {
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

/// Subset template untuk ring: [count] kartu tersebar rata sepanjang
/// katalog. Baker dan painter memakai fungsi ini, jadi urutan `images`
/// selalu cocok dengan urutan kartu.
List<LayoutTemplate> ringPickedTemplates(
  List<LayoutTemplate> templates, {
  int count = 14,
}) {
  if (templates.isEmpty) return templates;
  final n = math.min(count, templates.length);
  return [for (var i = 0; i < n; i++) templates[(i * templates.length) ~/ n]];
}

/// Parameter satu frame intro: helix → terowongan → flash → ring diam.
/// Semua field di-lerp dari satu [p], jadi fase tidak pernah melompat.
typedef RingPhase = ({
  double tilt,
  double cameraZ,
  double lift,
  double radius,
  double helixMix,
  double flash,
  double saturation,
});

double _seg(double p, double a, double b) => ((p - a) / (b - a)).clamp(0, 1);
double _lerp(double t, double a, double b) => a + (b - a) * t;

RingPhase ringPhase(double p, Size size, double r) {
  final t1 = _seg(p, 0.00, 0.30); // helix
  final t2 = _seg(p, 0.30, 0.52); // masuk terowongan
  final t3 = _seg(p, 0.55, 0.85); // mendarat
  final t4 = _seg(p, 0.85, 1.00); // diam
  // Radius dan z menyusut ke depan, jadi tahap belakang jadi target tahap
  // depan: tidak ada lompatan antar fase.
  final restTilt = _lerp(t4, 0.42, 0.30);
  return (
    tilt: _lerp(t2, _lerp(t1, 0.30, 0.55), _lerp(t3, 1.15, restTilt)),
    cameraZ: _lerp(t3, _lerp(t2, 0.0, -r * 1.6), 0.0),
    lift: size.height * 0.10,
    radius: _lerp(t3, _lerp(t2, r * 1.15, r * 0.9), r),
    helixMix: 1 - t2,
    flash: p > 0.48 && p < 0.60 ? math.sin(_seg(p, 0.48, 0.60) * math.pi) : 0,
    saturation: _seg(p, 0.52, 0.62),
  );
}

