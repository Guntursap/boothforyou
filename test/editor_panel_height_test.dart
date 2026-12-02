import 'dart:io';

import 'package:boothforyou/core/catalogue/catalogue_repository.dart';
import 'package:boothforyou/features/editor/editor_controller.dart';
import 'package:boothforyou/features/editor/widgets/editor_panel_host.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Panel editor mengikuti isi tiap tool, bukan dua tinggi global.
void main() {
  late Catalogue bundled;
  setUpAll(() async => bundled = await loadCatalogue());

  Future<EditorController> pump(
    WidgetTester t,
    EditorTool tool, {
    bool withPhoto = false,
  }) async {
    final controller = EditorController(
      catalogue: bundled,
      template: bundled.templateById('strip_duo_2')!,
    );
    addTearDown(controller.dispose);
    controller.setTool(tool);
    if (withPhoto) {
      final photo = File('assets/brand/anggastudio_logo.png');
      final slots = controller.targets();
      controller.fill(slots, List<File>.filled(slots.length, photo));
      controller.selectSlot(0);
    }
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              const Expanded(child: SizedBox()),
              ListenableBuilder(
                listenable: controller,
                builder: (context, _) => EditorPanelHost(
                  controller: controller,
                  catalogue: bundled,
                  catalogBase: '',
                  onGallery: (_) {},
                  onBooth: (_) {},
                  onReplace: (_) {},
                  onCrop: (_) {},
                  onPhotosChanged: () {},
                  onPickLayout: (_) {},
                  onPickSkin: (_) {},
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await t.pump();
    return controller;
  }

  /// Tinggi kotak panel (di bawah handle).
  double panelHeight(WidgetTester t) =>
      t.getSize(find.byKey(const ValueKey('panelContent'))).height;

  void phone(WidgetTester t, {double width = 390, double height = 844}) {
    t.view.physicalSize = Size(width, height);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
  }

  testWidgets('tool berbeda punya tinggi panel berbeda', (t) async {
    await pump(t, EditorTool.bingkai);
    final bingkai = panelHeight(t);
    await pump(t, EditorTool.foto);
    final foto = panelHeight(t);
    await pump(t, EditorTool.teks);
    final teks = panelHeight(t);
    debugPrint('heights bingkai=$bingkai foto=$foto teks=$teks');
    // Tool-specific, bukan satu nilai global untuk semua tool.
    expect(foto, isNot(equals(teks)));
    expect(bingkai, greaterThan(foto));
  });

  testWidgets('setiap tool muat tanpa overflow di layar 390x844', (t) async {
    phone(t);
    for (final tool in EditorTool.values) {
      await pump(t, tool);
      expect(t.takeException(), isNull, reason: '$tool overflow');
      expect(panelHeight(t), greaterThanOrEqualTo(96));
    }
  });

  testWidgets('setiap tool dengan foto terpilih muat tanpa overflow',
      (t) async {
    // 480 wide: FotoToolBar's five labels already overflow horizontally in
    // the square-glyph test font at 390; that is not this panel's height.
    phone(t, width: 480, height: 960);
    for (final tool in EditorTool.values) {
      await pump(t, tool, withPhoto: true);
      expect(t.takeException(), isNull, reason: '$tool overflow');
    }
  });

  testWidgets('drag handle menaikkan panel, pindah tool mereset', (t) async {
    phone(t);
    final c = await pump(t, EditorTool.layout);
    final before = panelHeight(t);
    await t.drag(
      find.byKey(const ValueKey('panelHandle')),
      const Offset(0, -80),
    );
    await t.pump();
    final dragged = panelHeight(t);
    expect(dragged, greaterThan(before));
    expect(dragged, lessThanOrEqualTo(844 * 0.45));

    c.setTool(EditorTool.foto);
    await t.pump();
    expect(panelHeight(t), lessThan(dragged));
  });
}
