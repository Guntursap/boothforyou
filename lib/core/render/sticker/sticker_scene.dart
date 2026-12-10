import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../catalogue/models.dart';
import 'decor_layout.dart';
import 'die_cut_sticker.dart';
import 'image_sticker.dart';
import 'shape_sticker.dart';
import 'sticker_layout.dart';
import 'sticker_model.dart';

/// Layer stiker satu skin: decor (dressing) → stiker shape → stiker
/// asset. Posisi dihitung fungsi murni di `decor_layout.dart` dan
/// `sticker_layout.dart`; widget ini hanya merakit `Stack`.
class StickerScene extends StatelessWidget {
  final LayoutTemplate layout;
  final SkinDef skin;
  final double scale;
  final Map<String, ui.Image> assets;

  const StickerScene({
    super.key,
    required this.layout,
    required this.skin,
    required this.scale,
    required this.assets,
  });

  @override
  Widget build(BuildContext context) {
    final stickers = skin.raw['stickers'] as Map?;
    final items = (stickers?['items'] as List?) ?? const [];
    final decor = (skin.raw['decor'] as List?) ?? const [];
    if (items.isEmpty && decor.isEmpty) {
      return const SizedBox.shrink();
    }
    final s = scale;
    final w = layout.canvasW * s;
    final h = layout.canvasH * s;
    final shortSide = min(layout.canvasW, layout.canvasH) * s;
    // App asli menjaga rect tanggal (`TemplateCaption.rect()`) plus
    // `0.4 * unit`, `unit = min(canvasW, canvasH)`.
    final cap = layout.caption;
    final placed = stickers == null
        ? const <PlacedSticker>[]
        : placeStickers(
            items: items,
            stickers: stickers,
            slots: layout.stickerSlots,
            // Seed identik dengan perilaku sebelumnya: hash objek id.
            seed: skin.id.hashCode ^ layout.id.hashCode,
            w: w,
            h: h,
            shortSide: shortSide,
            keepClear: cap == null
                ? null
                : Rect.fromLTWH(
                    cap.x * s,
                    cap.y * s,
                    cap.w * s,
                    cap.h * s,
                  ).inflate(0.4 * shortSide),
          );
    final bands = skin.raw['bands'] as Map?;
    final band = BandScale.fromSkin(skin, layout);
    return SizedBox(
      width: w,
      height: h,
      child: Stack(
        children: [
          for (final m in decor)
            if (m is Map) ..._decorTiles(m, bands, band, s),
          for (final p in placed)
            if (p.asset == null)
              Positioned(
                left: p.rect.left,
                top: p.rect.top,
                width: p.rect.width,
                height: p.rect.height,
                child: Transform.rotate(
                  angle: p.rotation,
                  child: ShapeSticker(shape: p.shape, color: p.color),
                ),
              ),
          // Asset stickers paint from decoded images (no re-decode).
          for (final p in placed)
            if (p.asset != null && assets[p.asset] != null)
              Positioned(
                left: p.rect.left,
                top: p.rect.top,
                width: p.rect.width,
                height: p.rect.height,
                child: Transform.rotate(
                  angle: p.rotation,
                  child: ImageSticker(image: assets[p.asset]!),
                ),
              ),
        ],
      ),
    );
  }

  /// Satu item decor (boleh berupa beberapa tile bila `repeat`): gambar
  /// asset (opsional dengan halo die-cut) atau shape prosedural. Item tanpa
  /// payload, atau aset yang belum termuat, tidak menggambar apa pun.
  Iterable<Widget> _decorTiles(
    Map m,
    Map? bands,
    BandScale band,
    double scale,
  ) sync* {
    final places = placeDecorTiles(
      m,
      band: band,
      layout: layout,
      scale: scale,
      bands: bands,
    );
    for (final place in places) {
      final img = place.asset != null ? assets[place.asset] : null;
      if (place.shape == null && img == null) continue;
      Widget art = place.shape != null
          ? ShapeSticker(shape: place.shape, color: place.color)
          : ImageSticker(image: img!);
      if (place.dieCut && img != null) {
        art = DieCutSticker(image: img, child: art);
      }
      yield Positioned(
        left: place.rect.left,
        top: place.rect.top,
        width: place.rect.width,
        height: place.rect.height,
        child: art,
      );
    }
  }
}
