import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:boothforyou/core/catalogue/catalogue_repository.dart';
import 'package:boothforyou/core/catalogue/models.dart';
import 'package:boothforyou/core/image/image_loader.dart';
import 'package:boothforyou/core/render/sticker/sticker_assets.dart';
import 'package:boothforyou/widgets/template_canvas.dart';

/// Bukti visual: render setiap skin bundel ke PNG agar bisa diperiksa
/// berdampingan dengan `ref_thanksgiving/`.
///
///   MATRIX_OUT=/tmp/skinmat flutter test test/skin_capture_test.dart
///   MATRIX_LAYOUTS=strip_duo_2 MATRIX_SKINS=happy_thanksgiving ...
///
/// Tanpa MATRIX_OUT test ini dilewati, jadi `flutter test` biasa tetap murah.
void main() {
  final out = Platform.environment['MATRIX_OUT'];
  if (out == null) {
    test('dilewati: set MATRIX_OUT', () {});
    return;
  }
  final onlyLayouts = (Platform.environment['MATRIX_LAYOUTS'] ?? '').split(',')
      .where((s) => s.isNotEmpty)
      .toList();
  final onlySkins = (Platform.environment['MATRIX_SKINS'] ?? '').split(',')
      .where((s) => s.isNotEmpty)
      .toList();
  const allLayouts = [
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
  TestWidgetsFlutterBinding.ensureInitialized();

  late Catalogue catalogue;
  late List<LayoutTemplate> layouts;
  late List<SkinDef> skins;

  setUpAll(() async {
    catalogue = await loadCatalogue();
    layouts = [
      for (final id in (onlyLayouts.isEmpty ? allLayouts : onlyLayouts))
        catalogue.templateById(id)!,
    ];
    skins = onlySkins.isEmpty
        ? catalogue.skins
        : [
            for (final id in onlySkins) catalogue.skinById(id)!,
          ];
  });

  testWidgets('render matriks skin', (tester) async {
    // Kanvas tertinggi 1080px; surface bawaan 800x600 memotongnya.
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1600, 2600);
    addTearDown(tester.view.reset);
    Directory(out).createSync(recursive: true);
    final cached = <String, ui.Image>{};
    Future<void> preload(SkinDef skin, LayoutTemplate layout) async {
      final paths = <String>{
        ...resolveStickerAssets(skin),
        for (final m in layout.layers)
          if (m['type'] == 'asset' && m['asset'] is String)
            m['asset'] as String,
      };
      for (final p in paths) {
        if (cached.containsKey(p)) continue;
        final img = await const BundledImageLoader().load(p);
        if (img != null) cached[p] = img;
      }
    }
    for (final layout in layouts) {
      final dw = math480(layout);
      final dh = dw * layout.canvasH / layout.canvasW;
      for (final skin in skins) {
        await tester.runAsync(() => preload(skin, layout));
        final key = GlobalKey();
        await tester.pumpWidget(MaterialApp(
          home: Center(
            child: RepaintBoundary(
              key: key,
              child: SizedBox(
                width: dw,
                height: dh,
                child: TemplateCanvas(
                  layout: layout,
                  skin: skin,
                  filters: const [],
                  photos: const [],
                  displayWidth: dw,
                  captionText: '3 DES 2026',
                  hideChrome: false,
                  loader: _MemLoader(cached),
                ),
              ),
            ),
          ),
        ));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await tester.runAsync(() => boundary.toImage()) ??
            (throw StateError('toImage gagal'));
        final data = await tester.runAsync(
            () => image.toByteData(format: ui.ImageByteFormat.png));
        final dir = Directory('$out/${layout.id}')..createSync(recursive: true);
        File('${dir.path}/${skin.id}.png')
            .writeAsBytesSync(data!.buffer.asUint8List());
      }
    }
  }, timeout: const Timeout(Duration(hours: 2)));
}

double math480(LayoutTemplate l) => l.canvasW >= l.canvasH ? 480 : 360;

class _MemLoader implements AssetImageLoader {
  _MemLoader(this.images);
  final Map<String, ui.Image> images;
  @override
  Future<ui.Image?> load(String path) async => images[path];
  @override
  void clear() {}
}
