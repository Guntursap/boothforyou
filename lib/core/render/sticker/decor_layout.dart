import 'package:flutter/material.dart';

import '../../catalogue/models.dart';
import 'decor_size.dart';
import 'sticker_model.dart';

/// Satu item `decor` yang sudah dipetakan ke px canvas.
class DecorPlacement {
  final Rect rect;
  final String? shape;
  final String? asset;
  final Color color;
  final bool dieCut;

  const DecorPlacement({
    required this.rect,
    required this.shape,
    required this.asset,
    required this.color,
    required this.dieCut,
  });
}

/// Theme dressing (header, footer, karakter) diposisikan band-local:
/// header di (0,0), body di bawah header, footer di dasar canvas; design
/// space dipetakan non-uniform ke canvas. Null berarti item tidak
/// menggambar apa pun (tanpa `shape` maupun `asset`).
DecorPlacement? placeDecor(
  Map item, {
  required BandScale band,
  required LayoutTemplate layout,
  required double scale,
  Map? bands,
}) {
  final dxx = band.dxx;
  final dyy = band.dyy;
  final bandName = item['band'] as String?;
  // Anchor point in canvas px. Sizes stay natural (design px): items
  // never squish. Header pins to the top, footer pins to the bottom,
  // body bridges between — this mirrors the original app on every
  // layout.
  final headerB = (bands?['header'] as num?)?.toDouble() ?? 0;
  final footerB = (bands?['footer'] as num?)?.toDouble() ?? 0;
  var ww = (item['width'] as num).toDouble() * scale;
  var hh = (item['height'] as num).toDouble() * scale;
  final ax = (item['x'] as num).toDouble() * dxx * scale;
  double ay;
  if (bands == null) {
    ay = (item['y'] as num).toDouble() * scale;
  } else if (bandName == 'footer') {
    final yAbs = (item['y'] as num).toDouble() + band.designH - footerB;
    ay = (layout.canvasH - (band.designH - yAbs)) * scale;
  } else if (bandName == 'body') {
    // Body decor maps through the body band, not by dyy from the
    // header: measured on the original app over 10 layouts, ay =
    // 0.09 * canvasH + 0.75 * dyy * (y + headerB) lands the pie and the
    // maple within ~6 design px everywhere (Story: pie 707 vs 707,
    // maple 1090 vs 1090 in the original; Grid, Polaroid and Duo match
    // too). The old headerB + y * dyy left the maple ~120-150 px too
    // low and the pie ~50-90 px too high. The one outlier is
    // strip_classic_3 (the authored-slots layout), off ~30 px either
    // way.
    final yAbs = (item['y'] as num).toDouble() + headerB;
    ay = (0.09 * layout.canvasH + 0.75 * dyy * yAbs) * scale;
  } else {
    ay = (item['y'] as num).toDouble() * scale;
  }
  final sized = responsiveDecorSize(
    item: item,
    bandName: bandName,
    ww: ww,
    hh: hh,
    ay: ay,
    dxx: dxx,
    dyy: dyy,
    canvasW: layout.canvasW,
    canvasH: layout.canvasH,
    scale: scale,
  );
  ww = sized.w;
  hh = sized.h;
  ay = sized.ay;
  var left = ax;
  var top = ay - hh / 2;
  switch (item['anchor'] as String?) {
    case 'left':
      break;
    case 'right':
      left -= ww;
    default:
      left -= ww / 2;
  }
  final shape = item['shape'] as String?;
  final asset = item['asset'] as String?;
  if (shape == null && asset == null) return null;
  return DecorPlacement(
    rect: Rect.fromLTWH(left, top, ww, hh),
    shape: shape,
    asset: asset,
    color: parseHex(item['color'] as String?, Colors.white),
    dieCut: item['diecut'] == true,
  );
}
