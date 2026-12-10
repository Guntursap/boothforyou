import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Photo-window outline for a themed slot.
///
/// The original app draws the window band along a shaped path, not a plain
/// rounded rectangle: `window.shape` selects `rect`, `round`, `wavy`,
/// `scallop` or `cloud`. Geometry here is in canvas pixels; [scale] is the
/// canvas px per design unit so the wave/bump sizes stay proportional to
/// the authored artwork.
Path slotShapePath({
  required Rect rect,
  required String? shape,
  required double radius,
  required double scale,
}) {
  final r = math.min(radius, rect.shortestSide / 2);
  switch (shape) {
    case 'wavy':
      return _wavy(rect, r, amp: 7 * scale, len: 72 * scale);
    case 'scallop':
      return _bumped(rect, r, bump: 76 * scale);
    // `cloud` reads as a smooth wide-radius window on the only reference
    // capture we have (happy_thanksgiving on polaroid_1): no bumps.
    default:
      return Path()
        ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(r)));
  }
}

/// Smallest wave cycle we draw, in pixels; shorter edges stay straight.
const _kMinWave = 6.0;

Path _wavy(Rect rect, double r, {required double amp, required double len}) {
  final path = Path();
  final l = rect.left, t = rect.top, rt = rect.right, b = rect.bottom;
  final step = math.max(len / 16, 1.0);
  final wamp = math.min(amp, rect.shortestSide * 0.08);
  final wlen = math.max(len, _kMinWave);

  void edge(Offset from, Offset to, Offset normal) {
    final span = (to - from).distance;
    // Cap samples: long edges of landscape strips otherwise emit hundreds
    // of points per side for a 7-unit amplitude.
    final n = math.min(math.max((span / step).ceil(), 2), 24);
    for (var i = 1; i <= n; i++) {
      final u = i / n;
      final p = Offset.lerp(from, to, u)!;
      final d = math.sin(u * span / wlen * 2 * math.pi) * wamp;
      final q = (i == n) ? to : p + normal * d;
      path.lineTo(q.dx, q.dy);
    }
  }

  path.moveTo(l + r, t);
  edge(Offset(l + r, t), Offset(rt - r, t), const Offset(0, -1));
  path.arcToPoint(Offset(rt, t + r), radius: Radius.circular(r));
  edge(Offset(rt, t + r), Offset(rt, b - r), const Offset(1, 0));
  path.arcToPoint(Offset(rt - r, b), radius: Radius.circular(r));
  edge(Offset(rt - r, b), Offset(l + r, b), const Offset(0, 1));
  path.arcToPoint(Offset(l, b - r), radius: Radius.circular(r));
  edge(Offset(l, b - r), Offset(l, t + r), const Offset(-1, 0));
  path.arcToPoint(Offset(l + r, t), radius: Radius.circular(r));
  path.close();
  return path;
}

/// Rounded rect with outward semicircular bumps on the straight edges,
/// separated by rounded corners — the `scallop`/`cloud` window outline.
Path _bumped(Rect rect, double r, {required double bump}) {
  final path = Path();
  final l = rect.left, t = rect.top, rt = rect.right, b = rect.bottom;
  final rad = math.max(math.min(bump, rect.shortestSide / 10), 2.0);

  void edge(Offset from, Offset to, Offset outward) {
    final span = (to - from).distance;
    final n = math.max((span / (rad * 2)).round(), 1);
    final chord = span / n;
    for (var i = 0; i < n; i++) {
      final a = Offset.lerp(from, to, i / n)!;
      final c = Offset.lerp(from, to, (i + 1) / n)!;
      // A semicircle bulging away from the rect: sweep so the midpoint
      // leaves the chord on [outward].
      final mid = Offset.lerp(a, c, 0.5)! + outward * (chord * 0.22);
      // Control point that puts the curve's apex on [mid].
      final control = mid * 2 - (a + c) / 2;
      path.quadraticBezierTo(control.dx, control.dy, c.dx, c.dy);
    }
  }

  path.moveTo(l + r, t);
  edge(Offset(l + r, t), Offset(rt - r, t), const Offset(0, -1));
  path.arcToPoint(Offset(rt, t + r), radius: Radius.circular(r));
  edge(Offset(rt, t + r), Offset(rt, b - r), const Offset(1, 0));
  path.arcToPoint(Offset(rt - r, b), radius: Radius.circular(r));
  edge(Offset(rt - r, b), Offset(l + r, b), const Offset(0, 1));
  path.arcToPoint(Offset(l, b - r), radius: Radius.circular(r));
  edge(Offset(l, b - r), Offset(l, t + r), const Offset(-1, 0));
  path.arcToPoint(Offset(l + r, t), radius: Radius.circular(r));
  path.close();
  return path;
}
