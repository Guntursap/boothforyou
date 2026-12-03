import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:boothforyou/core/catalogue/catalogue_repository.dart';
import 'package:boothforyou/core/catalogue/models.dart';
import 'package:boothforyou/core/render/sticker/decor_layout.dart';
import 'package:boothforyou/core/render/sticker/sticker_assets.dart';
import 'package:boothforyou/core/render/sticker/sticker_model.dart';
import 'package:boothforyou/widgets/canvas/slot_geometry.dart';
import 'package:boothforyou/widgets/canvas/slot_shape.dart';
import 'package:boothforyou/core/render/skin_painter.dart';
import 'package:boothforyou/widgets/canvas/slot_style.dart';

/// Setiap skin bundel × layout uji: aset ada, band tergambar, path bentuk
/// tidak keluar kotak, dan decor selebar kanvas menutup `[0, canvasW]`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const layoutIds = [
    'strip_duo_2',
    'strip_classic_3',
    'strip_portrait_3',
    'strip_twin_8',
    'strip_double_6',
    'strip_tilt_3',
    'strip_duo_round_2',
    'landscape_strip_3',
    'grid_pair_2',
    'polaroid_1',
  ];

  late Catalogue catalogue;
  late List<LayoutTemplate> layouts;

  setUpAll(() async {
    catalogue = await loadCatalogue();
    layouts = [
      for (final id in layoutIds)
        catalogue.templateById(id) ??
            (throw StateError('layout $id tidak ada di katalog')),
    ];
  });

  test('semua aset skin yang dirujuk ada di bundel', () {
    final missing = <String>[];
    for (final skin in catalogue.skins) {
      for (final path in resolveStickerAssets(skin)) {
        if (!File(path).existsSync()) missing.add('${skin.id}: $path');
      }
    }
    expect(missing, isEmpty, reason: missing.take(10).join(', '));
  });

  test('latar setiap skin dapat digambar tanpa error', () {
    // `y2k_baby` punya 5 warna gradient tanpa `stops`; Gradient.linear
    // melempar ArgumentError saat paint kalau stops tidak disintesis.
    final problems = <String>[];
    for (final skin in catalogue.skins) {
      for (final layout in layouts) {
        final recorder = PictureRecorder();
        final canvas = Canvas(recorder);
        try {
          SkinPainter(
            layout: layout,
            skin: skin,
            scale: 600 / layout.canvasW,
          ).paint(canvas, Size(600, 600 * layout.canvasH / layout.canvasW));
          recorder.endRecording();
        } catch (e) {
          problems.add('${skin.id}/${layout.id}: $e');
        }
      }
    }
    expect(problems, isEmpty,
        reason: '${problems.length} masalah:\n${problems.take(10).join('\n')}');
  });

  test('band, bentuk, dan decor benar di 10 layout uji', () {
    final problems = <String>[];
    for (final skin in catalogue.skins) {
      final themed = skin.raw['bands'] is Map;
      final bands = skin.raw['bands'] as Map?;
      for (final layout in layouts) {
        final scale = 600 / layout.canvasW;
        final resolver = SlotGeometryResolver(layout: layout, skin: skin);
        for (var i = 0; i < layout.slots.length; i++) {
          final geom = resolver.resolve(i, layout.slots[i]);
          final w = geom.w * scale;
          final h = geom.h * scale;
          if (!w.isFinite || !h.isFinite || w <= 0 || h <= 0) {
            problems.add('${skin.id}/${layout.id}/slot$i: ukuran $w×$h');
            continue;
          }
          final style = SlotStyle.resolve(
            layout: layout,
            skin: skin,
            geometry: geom,
            scale: scale,
            selected: false,
          );
          if (themed && style.frameBand <= 0) {
            problems.add('${skin.id}/${layout.id}/slot$i: band 0');
          }
          if (style.frameBand > 0.3 * math.min(w, h)) {
            problems.add(
                '${skin.id}/${layout.id}/slot$i: band ${style.frameBand.toStringAsFixed(1)} terlalu tebal');
          }
          final shape = style.shape;
          if (shape != null) {
            final rect = Rect.fromLTWH(0, 0, w, h);
            final path = slotShapePath(
              rect: rect,
              shape: shape,
              radius: style.radius.topLeft.x,
              scale: scale,
            );
            // Path.getBounds() is the control-point hull (quadratics
            // overstate it), so sample the curve itself.
            var minX = double.infinity, minY = double.infinity;
            var maxX = -double.infinity, maxY = -double.infinity;
            for (final metric in path.computeMetrics()) {
              final len = metric.length;
              for (var d = 0.0; d <= len; d += 2.0) {
                final t = metric.getTangentForOffset(d);
                if (t == null) continue;
                final p = t.position;
                minX = math.min(minX, p.dx);
                minY = math.min(minY, p.dy);
                maxX = math.max(maxX, p.dx);
                maxY = math.max(maxY, p.dy);
              }
            }
            // Scallop bumps bulge outward by <= 4.4% of the short side.
            final amp = math.max(0.05 * math.min(w, h), 7 * scale) + 2;
            if (minX < -amp ||
                minY < -amp ||
                maxX > w + amp ||
                maxY > h + amp) {
              problems.add(
                  '${skin.id}/${layout.id}/slot$i: $shape keluar kotak '
                  '(${minX.toStringAsFixed(1)},${minY.toStringAsFixed(1)})-'
                  '(${maxX.toStringAsFixed(1)},${maxY.toStringAsFixed(1)}) vs ${w.toStringAsFixed(0)}×${h.toStringAsFixed(0)}');
            }
            if (maxX - minX < w - 1 || maxY - minY < h - 1) {
              problems.add(
                  '${skin.id}/${layout.id}/slot$i: $shape tidak menutup slot');
            }
          }
          // Mini Bingkai: band tipis dinaikkan agar terlihat di 70 px.
          final mini = SlotStyle.resolve(
            layout: layout,
            skin: skin,
            geometry: geom,
            scale: scale,
            selected: false,
            thumbnail: true,
          );
          if (themed && mini.frameBand < 8.0) {
            problems.add(
                '${skin.id}/${layout.id}/slot$i: band mini ${mini.frameBand}');
          }
        }
        // Decor: setiap item harus punya rect berhingga, dan item yang
        // di-tile harus menutup kanvas dari x=0.
        final decor = (skin.raw['decor'] as List?)?.cast<Map>() ?? const [];
        for (final item in decor) {
          final tiles = placeDecorTiles(
            item,
            band: BandScale.fromSkin(skin, layout),
            layout: layout,
            scale: scale,
            bands: bands,
          );
          if (tiles.isEmpty) continue;
          for (final t in tiles) {
            if (!t.rect.left.isFinite ||
                !t.rect.top.isFinite ||
                !t.rect.width.isFinite ||
                !t.rect.height.isFinite) {
              problems.add('${skin.id}/${layout.id}: decor tidak berhingga');
            }
          }
          if (tiles.length > 1) {
            final canvasW = layout.canvasW * scale;
            if (tiles.first.rect.left > 0.01 ||
                tiles.last.rect.right < canvasW - 0.01) {
              problems.add(
                  '${skin.id}/${layout.id}: tile ${item['asset']} tidak menutup kanvas');
            }
          }
        }
      }
    }
    expect(problems, isEmpty,
        reason: '${problems.length} masalah:\n${problems.take(20).join('\n')}');
  });
}
