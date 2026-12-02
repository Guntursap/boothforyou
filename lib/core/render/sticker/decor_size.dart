import 'dart:math';

/// Responsive sizing for large header/footer art, measured against the
/// original app over all 100 Thanksgiving layouts: the original does NOT
/// draw decor at authored size. The turkey is min(0.26 * canvasH, 0.46 *
/// canvasW) wide with its bottom edge at 0.90 * canvasH (0.25 / 0.445
/// measured ~4% small on every layout). The title is drawn at its natural
/// design-mapped width (authored width * dxx) with the aspect ratio kept,
/// capped only so its height stays within ~0.19 * canvasH (the 0.365 * H
/// width cap measured earlier is that height cap expressed as a width;
/// applying it as a width cap on tall canvases shrank the title and, with
/// the old dyy height, flattened it). Its centre-y is the authored y
/// mapped by the mean of dxx and dyy (see below). Small sparkles keep
/// authored size (no data they differ).
({double w, double h, double ay}) responsiveDecorSize({
  required Map item,
  required String? bandName,
  required double ww,
  required double hh,
  required double ay,
  required double dxx,
  required double dyy,
  required double canvasW,
  required double canvasH,
  required double scale,
}) {
  final authoredW = (item['width'] as num).toDouble();
  if (authoredW < 100) return (w: ww, h: hh, ay: ay);
  if (bandName == 'header') {
    final authoredH = (item['height'] as num).toDouble();
    final naturalW = authoredW * dxx * scale;
    // Cap the height at ~0.19 * canvasH; the width follows from the
    // aspect ratio.
    final maxH = 0.19 * canvasH * scale;
    final naturalH = naturalW * (authoredH / authoredW);
    ww = naturalH > maxH ? maxH * (authoredW / authoredH) : naturalW;
    hh = ww * (authoredH / authoredW);
    // Centre-y is mapped by a power of the two design scales,
    // dxx^0.75 * dyy^0.7, not by dyy alone and not by their mean: dyy
    // alone leaves the title ~45 design px too high on a tall canvas
    // (Story, dxx 1.8 / dyy 1.07) and the mean still leaves the orange
    // word ~26 px too high (cy 199 vs 225 in the original), while the
    // power lands Story within 2 px and keeps Classic exact (dxx = dyy =
    // 1) and Grid within ~6 px. Measured on the original app.
    ay = (item['y'] as num).toDouble() *
        pow(dxx, 0.75) *
        pow(dyy, 0.7) *
        scale;
  } else if (bandName == 'footer') {
    final targetW = min(0.26 * canvasH * scale, 0.46 * canvasW * scale);
    final k = targetW / ww;
    ww = targetW;
    hh *= k;
    ay = 0.90 * canvasH * scale - hh / 2;
  }
  return (w: ww, h: hh, ay: ay);
}
