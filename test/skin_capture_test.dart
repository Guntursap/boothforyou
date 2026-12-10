import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:boothforyou/core/catalogue/catalogue_repository.dart';
import 'package:boothforyou/core/catalogue/models.dart';
import 'package:boothforyou/core/image/image_loader.dart';
import 'package:boothforyou/core/render/sticker/sticker_assets.dart';
import 'package:boothforyou/features/editor/picker/picker_preview.dart';
import 'package:boothforyou/features/editor/panels/common/skin_thumb_mini.dart';
import 'package:boothforyou/features/home/widgets/project_preview.dart';
import 'package:boothforyou/widgets/template_canvas.dart';

/// Bukti visual: render setiap skin bundel ke PNG agar bisa diperiksa
/// berdampingan dengan `ref_thanksgiving/` atau `ref_skins/`.
///
///   MATRIX_OUT=/tmp/skinmat flutter test test/skin_capture_test.dart
///   MATRIX_OUT=/tmp/skinplaces MATRIX_MODE=places \
///     MATRIX_LAYOUTS=strip_duo_2 MATRIX_SKINS=notebook ...
///
/// `MATRIX_MODE=canvas` (default) menulis `$MATRIX_OUT/<layout>/<skin>.png`:
/// kanvas 480 design unit. `MATRIX_EDITOR_W` (default 360) mengatur lebar
/// kanvas editor di mode `places` — 146 meniru skala capture referensi.
/// `MATRIX_MODE=places` menulis
/// `$MATRIX_OUT/places/<layout>/<skin>/{home,picker,editor,panel,panel3x}.png`
/// — empat tempat skin tampil di app (thumbnail Home, kartu picker, kanvas
/// editor, tile panel Bingkai).
///
/// Tanpa MATRIX_OUT test ini dilewati, jadi `flutter test` biasa tetap murah.
void main() {
  final out = Platform.environment['MATRIX_OUT'];
  if (out == null) {
    test('dilewati: set MATRIX_OUT', () {});
    return;
  }
  final mode = Platform.environment['MATRIX_MODE'] ?? 'canvas';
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

  if (mode == 'places') {
    testWidgets('render empat tempat skin', (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1600, 2600);
      addTearDown(tester.view.reset);
      final cached = <String, ui.Image>{};
      final loader = _MemLoader(cached);
      final filter = catalogue.filters.first;
      String captionText(LayoutTemplate t) =>
          t.caption?.resolve(DateTime.now(), locale: 'id') ?? '';

      Future<void> shot(String path, GlobalKey key,
          {double pixelRatio = 1}) async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image =
            await tester.runAsync(() => boundary.toImage(pixelRatio: pixelRatio)) ??
                (throw StateError('toImage gagal: $path'));
        final data = await tester.runAsync(
            () => image.toByteData(format: ui.ImageByteFormat.png));
        File(path).writeAsBytesSync(data!.buffer.asUint8List());
      }

      // Lebar kanvas editor. `MATRIX_EDITOR_W=146` meniru skala capture
      // referensi (kanvas 146 px), satu-satunya cara membandingkan band
      // sub-piksel secara adil.
      final editorW = double.tryParse(
              Platform.environment['MATRIX_EDITOR_W'] ?? '') ??
          360.0;
      for (final layout in layouts) {
        final canvasW = editorW;
        final canvasH = canvasW * layout.canvasH / layout.canvasW;
        for (final skin in skins) {
          await tester.runAsync(() => _preload(cached, skin, layout));
          final dir = Directory('$out/places/${layout.id}/${skin.id}')
            ..createSync(recursive: true);

          // 1. Home: ProjectTile memakai ProjectPreview di lebar kolom.
          final homeKey = GlobalKey();
          await tester.pumpWidget(MaterialApp(
            home: Center(
              child: SizedBox(
                width: 180,
                height: 180 * layout.canvasH / layout.canvasW,
                child: RepaintBoundary(
                  key: homeKey,
                  child: ProjectPreview(
                    template: layout,
                    skin: skin,
                    captionText: captionText(layout),
                    loader: loader,
                  ),
                ),
              ),
            ),
          ));
          await shot('${dir.path}/home.png', homeKey);

          // 2. Picker `/new`: PickerCard = PickerPreview di panel #1C1C1E.
          final pickerKey = GlobalKey();
          await tester.pumpWidget(MaterialApp(
            home: Center(
              child: SizedBox(
                width: 180,
                height: 180 * layout.canvasH / layout.canvasW + 24,
                child: RepaintBoundary(
                  key: pickerKey,
                  child: PickerPreview(
                    template: layout,
                    skin: skin,
                    dressed: true,
                    filter: filter,
                    width: 180,
                    loader: loader,
                  ),
                ),
              ),
            ),
          ));
          await shot('${dir.path}/picker.png', pickerKey);

          // 3. Kanvas editor: lebar penuh, tanpa chrome seleksi.
          final editorKey = GlobalKey();
          await tester.pumpWidget(MaterialApp(
            home: Center(
              child: SizedBox(
                width: canvasW,
                height: canvasH,
                child: RepaintBoundary(
                  key: editorKey,
                  child: ColoredBox(
                    color: const Color(0xFF202020),
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: TemplateCanvas(
                        layout: layout,
                        skin: skin,
                        filters: [filter],
                        photos: const [],
                        displayWidth: canvasW,
                        captionText: captionText(layout),
                        hideChrome: false,
                        loader: loader,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ));
          await shot('${dir.path}/editor.png', editorKey);

          // 4. Panel Bingkai: SkinThumbMini 70x88 di atas panel gelap.
          final panelKey = GlobalKey();
          await tester.pumpWidget(MaterialApp(
            home: Center(
              child: RepaintBoundary(
                key: panelKey,
                child: ColoredBox(
                  color: const Color(0xFF202020),
                  child: SkinThumbMini(
                    layout: layout,
                    skin: skin,
                    loader: loader,
                  ),
                ),
              ),
            ),
          ));
          await shot('${dir.path}/panel.png', panelKey);
          await shot('${dir.path}/panel3x.png', panelKey, pixelRatio: 3);
        }
      }
    }, timeout: const Timeout(Duration(hours: 2)));
    return;
  }

  testWidgets('render matriks skin', (tester) async {
    // Kanvas tertinggi 1080px; surface bawaan 800x600 memotongnya.
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1600, 2600);
    addTearDown(tester.view.reset);
    Directory(out).createSync(recursive: true);
    final cached = <String, ui.Image>{};
    for (final layout in layouts) {
      final dw = math480(layout);
      final dh = dw * layout.canvasH / layout.canvasW;
      for (final skin in skins) {
        await tester.runAsync(() => _preload(cached, skin, layout));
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

/// Decode every asset these two layers need, once per (skin, layout).
Future<void> _preload(
    Map<String, ui.Image> cached, SkinDef skin, LayoutTemplate layout) async {
  final paths = <String>{
    ...resolveStickerAssets(skin),
    // Pola `tile` (halloween) juga webp: tanpa pregload, codec menggantung di
    // lingkungan test dan render kehilangan polanya.
    if ((skin.raw['pattern'] as Map?)?['asset'] is String)
      (skin.raw['pattern'] as Map)['asset'] as String,
    for (final m in layout.layers)
      if (m['type'] == 'asset' && m['asset'] is String) m['asset'] as String,
  };
  for (final p in paths) {
    if (cached.containsKey(p)) continue;
    final img = await const BundledImageLoader().load(p);
    if (img != null) cached[p] = img;
  }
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
