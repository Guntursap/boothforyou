import 'dart:math' as math;

import '../../core/catalogue/models.dart';
import '../../core/render/sticker/sticker_model.dart';

/// Caption for the date pill. Theme skins define their own caption in
/// `skin.raw['caption']` — (x, y) is the pill centre, y measured from
/// the top of the footer band in design space — and that is what the
/// original app renders: diukur di `ref_layout_themes` untuk 24 layout ×
/// skin tema, pusat pill app asli selalu di posisi skin (86,2..90,1%
/// tinggi kanvas), termasuk layout caption-atas seperti `strip_header_3`
/// (layout caption 4,4%, ref pill 90,1%) dan `grid_frame_8` (tengah 50%,
/// ref pill 86,2%). Slot caption-atas di ref dipakai teks decor skin.
/// `layout.caption` menang hanya pada skin tanpa blok `caption` (skin
/// legacy): ref `halloween`/`kawung_legacy` menaruh pill tepat di pusat
/// `layout.caption` (strip_header_3 4,4%, single_magazine_1 8,5%). Satu
/// pengecualian disengaja per kelas layout: (1) layout dengan
/// `captionSpace` > 0 (>25% kanvas di puncak disediakan untuk pill, artwork
/// header + `themeSlots` sudah diturunkan di JSON); (2) layout caption-
/// TENGAH (`grid_frame_8`) menaruh pill di pusat lubang grid slot temanya.
/// Ukuran/font tetap dari skin. Layout caption tetap gerbang (tanpa layout
/// caption = tanpa pill) dan tetap jadi fallback.
CaptionDef? resolveCaption(LayoutTemplate layout, SkinDef skin) {
  final layoutCaption = layout.caption;
  if (layoutCaption == null) return null;
  final cap = skin.raw['caption'];
  final bands = skin.raw['bands'];
  if (cap is! Map || bands is! Map) return layoutCaption;
  final designW = (bands['designWidth'] as num?)?.toDouble() ?? layout.canvasW;
  final designH = (bands['designHeight'] as num?)?.toDouble() ?? layout.canvasH;
  final footerB = (bands['footer'] as num?)?.toDouble() ?? 0;
  if (designW <= 0 || designH <= 0) return layoutCaption;
  final cx = (cap['x'] as num?)?.toDouble();
  final cy = (cap['y'] as num?)?.toDouble();
  final w = (cap['width'] as num?)?.toDouble();
  final h = (cap['height'] as num?)?.toDouble();
  if (cx == null || cy == null || w == null || h == null) {
    return layoutCaption;
  }
  final dxx = layout.canvasW / designW;
  final dyy = layout.canvasH / designH;
  final skinFont = (cap['fontSize'] as num?)?.toDouble();
  final skinSpacing = (cap['letterSpacing'] as num?)?.toDouble();
  // Pill mengikuti skala artwork skin, bukan `dxx`/`dyy`: diukur di
  // `ref_layout_themes` (trick_or_treat, 4 skin) lebar pill / font selalu
  // ~8,4 dan tinggi band pill ~1,6 font, jadi font = skinFont * art.
  //   classic   art 1,00 font 24  (pill 221,9x45,2)
  //   duo       art 1,00 font 24  (203,7x38,5)  - dyy 0,67 sempat 17,8
  //   polaroid  art 1,07 font 25,8 (218,4x38,4) - 0,74*dxx 33 terlalu besar
  //   landscape art 0,50 font 12  ( 99,3x16,6)  - dxx 3,0 sempat 53
  //   double_8  art 1,50 font 36  (304,1x57,5)
  // `art` juga yang dipakai decor (lihat BandScale.artwork), jadi pill dan
  // artwork skin tidak bisa berselisih skala lagi.
  final art = BandScale.fromSkin(skin, layout).artwork;
  final ww = w * art;
  // Font layout hanya batas atas: skin tetap yang menentukan ukuran pill,
  // layout yang lebih kecil (mis. strip_duo_2 font 26) tidak memotongnya
  // karena ref-nya tetap 24 design.
  final resolvedFont = skinFont == null
      ? layoutCaption.fontSize * dyy
      : skinFont * art;
  // The pill must be tall enough for its own font: the skin's pill
  // height (52 design px) was authored for the skin's 24px font.
  final resolvedH = math.max(h * art, resolvedFont * 1.5);
  // Pill duduk di 178 design unit di atas dasar design skin
  // (`bands.designHeight - (caption.y + designHeight - bands.footer)`);
  // jarak itu diskalakan `art` seperti artwork footer. Diukur: classic
  // dasar-185 (art 1,0), duo 166,5, landscape 84,8 (0,5), double_8 252,7
  // (1,5), polaroid 180,5 (1,07) - selisih <=7 design unit, di dalam
  // toleransi deteksi canvas_rect capture.
  final bottomGap = (designH - (cy + designH - footerB)) * art;
  // Dua kelas layout memakai rect caption layout alih-alih posisi footer
  // skin, ukuran/font tetap dari skin supaya pill tidak berubah jadi
  // selebar slot. 55 layout lain tetap di posisi skin (diukur di
  // `ref_layout_themes`, CATATAN §22.3).
  final layoutCx = layoutCaption.x + layoutCaption.w / 2;
  final layoutCy = layoutCaption.y + layoutCaption.h / 2;
  // Pill di puncak hanya untuk layout yang menyediakan pitanya di JSON
  // (`captionSpace` > 0: artwork header + themeSlots sudah diturunkan).
  // Tanpa pita itu pill di atas cuma menimpa banner header — hasil ukur
  // 2026-12: strip_header_3/4 jadi ruang mati 0..140 dan jarak banner ke
  // foto 16 design, jadi dua layout itu kembali ke posisi skin.
  final topBand = layout.captionSpace > 0 && layoutCy < layout.canvasH * 0.25;
  final midBand = layout.captionSpace <= 0 &&
      layoutCy >= layout.canvasH * 0.25 &&
      layoutCy < layout.canvasH * 0.75;
  final double pillCx, pillCy;
  if (topBand) {
    pillCx = layoutCx;
    pillCy = layoutCy;
  } else if (midBand) {
    // Pusat lubang = pusat bbox slot yang benar-benar digambar skin, bukan
    // pusat `layout.caption`: grid tema di-deflate ke badan skin
    // (grid_frame_8 themeSlots 93..984 x 192..828 -> lubang 538,5 / 510),
    // sedangkan pusat caption layout (540 / 540) jatuh 30 design di bawah
    // lubangnya. Untuk skin tanpa `themeSlots` tetap pusat layout caption.
    final rects = layout.themeSlots;
    if (rects != null && rects.isNotEmpty) {
      var x0 = rects.first.x, x1 = rects.first.x + rects.first.w;
      var y0 = rects.first.y, y1 = rects.first.y + rects.first.h;
      for (final r in rects.skip(1)) {
        x0 = math.min(x0, r.x);
        x1 = math.max(x1, r.x + r.w);
        y0 = math.min(y0, r.y);
        y1 = math.max(y1, r.y + r.h);
      }
      pillCx = (x0 + x1) / 2;
      pillCy = (y0 + y1) / 2;
    } else {
      pillCx = layoutCx;
      pillCy = layoutCy;
    }
  } else {
    pillCx = cx * dxx;
    pillCy = layout.canvasH - bottomGap;
  }
  return CaptionDef(
    x: pillCx - ww / 2,
    y: pillCy - resolvedH / 2,
    w: ww,
    h: resolvedH,
    defaultText: layoutCaption.defaultText,
    fontSize: resolvedFont,
    uppercase: layoutCaption.uppercase,
    align: layoutCaption.align,
    useAccent: layoutCaption.useAccent,
    letterSpacing: skinSpacing == null
        ? layoutCaption.letterSpacing * dyy
        : math.min(layoutCaption.letterSpacing * dyy, skinSpacing * art),
  );
}
