import 'package:material_ui/material_ui.dart';

import '../../catalogue/models.dart';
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
  final dyy = band.dyy;
  // Artwork (bukan layout slot) ditarik pada skala `band.artwork`, dengan
  // jarak tepi canvas ikut skala itu. Diukur di `ref_layout_themes`:
  // landscape 1800x600 butuh 0,5 (ribbon pitch 288 vs authored 560,5,
  // pumpkin 98,6 vs 190) dan `strip_double_8` 1200x1800 butuh 1,5
  // (pumpkin 185 vs 190·1,5 = 285 ... terukur 184,9 = 190·0,97 dari
  // posisi tepi, bukan authored x). Strip 600-wide tetap 1.
  final art = band.artwork;
  final bandName = item['band'] as String?;
  final headerB = (bands?['header'] as num?)?.toDouble() ?? 0;
  final footerB = (bands?['footer'] as num?)?.toDouble() ?? 0;
  final ww = (item['width'] as num).toDouble() * art * scale;
  final hh = (item['height'] as num).toDouble() * art * scale;
  // Anchor x mengikuti tepi kanvas untuk skin ber-`bands`: `x` authored di
  // kanvas design skin (600 wide), sementara kanvas layout bisa jauh lebih
  // lebar (landscape 1800). `x * art` menumpuk semua artwork skin 600-wide
  // di seperenam kiri — terukur di `ref_layout_themes`: script
  // `happy_thanksgiving` duduk di x 46..260 padahal ref 797..1010, turkey
  // footer di 68..232 padahal ref 818..982. Ref menaruh item anchor kiri
  // dari tepi kiri, anchor kanan dari tepi kanan, anchor tengah di pusat
  // kanvas; `art` hanya menskalakan jaraknya. Kanvas selebar design skin
  // (strip 600-wide) menghasilkan angka yang sama seperti sebelumnya, dan
  // `strip_double_8`/`story_*` (lebih lebar dari 600) ikut terpusat.
  final designW = (bands?['designWidth'] as num?)?.toDouble();
  final itemX = (item['x'] as num).toDouble();
  final anchorName = item['anchor'] as String?;
  // `x` authored adalah PUSAT item (bukan tepi): ref menaruh item ber-anchor
  // kiri sejauh `x` dari tepi kiri, item ber-anchor kanan sejauh
  // `designW - x` dari tepi kanan, dan item tengah di pusat kanvas — lalu
  // badannya digeser setengah lebarnya. Diukur ulang di `ref_layout_themes`
  // setelah aturan tepi dipasang: bbox band `strip_header_3` footer
  // 4..596 vs 4..574 (varian tepi 98..510), `landscape_strip_3` footer
  // 33..1796 vs 40..1760, `story_tilt_3` footer 4..1076 vs 6..1038.
  final double left;
  if (bands == null || designW == null || designW <= 0) {
    final ax = itemX * art * scale;
    left = switch (anchorName) {
      'right' => ax - ww,
      'left' => ax,
      _ => ax - ww / 2,
    };
  } else {
    final canvasW = layout.canvasW * scale;
    final centerX = switch (anchorName) {
      'left' => itemX * art * scale,
      'right' => canvasW - (designW - itemX) * art * scale,
      _ => canvasW / 2 + (itemX - designW / 2) * art * scale,
    };
    left = centerX - ww / 2;
  }
  double ay;
  if (bands == null) {
    ay = (item['y'] as num).toDouble() * scale;
  } else if (bandName == 'footer') {
    // Footer diukur dari dasar canvas: jarak authored ke dasar canvass
    // (designH - yAbs) ikut `art`. strip_classic 199,2 (authored 199,5),
    // landscape 84,7 ≈ 199,5·0,5 - 15, polaroid 205,9 ≈ 199,5·1,075.
    final yAbs = (item['y'] as num).toDouble() + band.designH - footerB;
    final gap = (band.designH - yAbs) * art;
    ay = (layout.canvasH - gap) * scale;
  } else if (bandName == 'body') {
    // Body: `y` authoring sudah posisi absolut di design skin, bukan
    // band-local, dan pemetaannya bukan jarak-dari-dasar: rumus puncak
    // `0.09H + 0.75 * dyy * (y + headerB)` dicocokkan ke ref di 10
    // layout (body_1 classic terukur cy 654 vs rumus 651,6). Diukur
    // ulang di `ref_layout_themes` untuk 18 layout.
    final yAbs = (item['y'] as num).toDouble() + headerB;
    ay = (0.09 * layout.canvasH + 0.75 * dyy * yAbs) * scale;
  } else {
    // Header menempel di atas: `y` band-local ikut `art`, bukan jarak dari
    // dasar. Diukur: classic header_1 (y 84,75 h 129,5) -> puncak 20,0 vs
    // ref 20,5; landscape art 0,5 -> puncak 10,0 vs ref 16,6. Versi
    // jarak-dari-dasar menaruhnya di y = 600 - 857 = -257 (keluar kanvas).
    // `layout.captionSpace` (unit design) menggeser seluruh artwork header
    // turun: layout caption-atas menyediakan pita puncak untuk pill tanggal,
    // jadi banner/script skin tidak lagi tertimpa pill.
    final yAbs = (item['y'] as num).toDouble();
    ay = (yAbs * art + layout.captionSpace) * scale;
  }
  // The original draws decor at its authored size in canvas design units
  // (measured on trick_or_treat, pass_the_pie and happy_thanksgiving):
  // no height-fraction scaling and no per-band capping.
  final top = ay - hh / 2;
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

/// Decor items to paint, with `repeat` (and band-wide artwork) tiled
/// horizontally across the canvas.
///
/// The original app repeats an item flagged `repeat`, and also tiles any
/// header/footer artwork that spans at least 90% of the skin's design width:
/// `trick_or_treat`'s 560.5-wide ribbon is drawn about twice across the
/// canvas while a 453-wide card is drawn once.
List<DecorPlacement> placeDecorTiles(
  Map item, {
  required BandScale band,
  required LayoutTemplate layout,
  required double scale,
  Map? bands,
}) {
  final base = placeDecor(
    item,
    band: band,
    layout: layout,
    scale: scale,
    bands: bands,
  );
  if (base == null) return const [];
  final designW = (bands?['designWidth'] as num?)?.toDouble() ?? 600;
  final authoredW = (item['width'] as num?)?.toDouble() ?? 0;
  final repeat = item['repeat'] == true ||
      (bands != null && designW > 0 && authoredW >= designW * 0.9);
  if (!repeat) return [base];
  final pitch = base.rect.width;
  if (pitch < 1) return [base];
  final canvasW = layout.canvasW * scale;
  // Keep the authored phase (base.rect.left) and start one tile earlier so
  // `[0, canvasW]` is always covered — starting at 0 crops wide art at the
  // right edge when the authored offset is not 0.
  final phase = ((base.rect.left % pitch) + pitch) % pitch;
  final start = phase == 0 ? 0.0 : phase - pitch;
  final tiles = <DecorPlacement>[];
  for (var x = start; x < canvasW; x += pitch) {
    tiles.add(DecorPlacement(
      rect: Rect.fromLTWH(x, base.rect.top, pitch, base.rect.height),
      shape: base.shape,
      asset: base.asset,
      color: base.color,
      dieCut: base.dieCut,
    ));
  }
  return tiles;
}
