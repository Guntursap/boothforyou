import 'dart:io';

import 'package:boothforyou/core/catalogue/catalogue_repository.dart';
import 'package:boothforyou/features/editor/editor_controller.dart';
import 'package:boothforyou/features/editor/panels/common/color_section_row.dart';
import 'package:boothforyou/features/editor/panels/common/toggle_row.dart';
import 'package:boothforyou/features/editor/panels/skin_carousel.dart';
import 'package:boothforyou/features/editor/widgets/editor_panel_host.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// Sheet panel editor punya satu tinggi tetap per tool: memilih atau
/// menghapus foto tidak mengubah tingginya.
void main() {
  late Catalogue bundled;
  setUpAll(() async => bundled = await loadCatalogue());

  Future<EditorController> pump(
    WidgetTester t,
    EditorTool tool, {
    bool withPhoto = false,
    String templateId = 'strip_duo_2',
  }) async {
    final controller = EditorController(
      catalogue: bundled,
      template: bundled.templateById(templateId)!,
    );
    addTearDown(controller.dispose);
    controller.setTool(tool);
    if (withPhoto) {
      final photo = File('test/fixtures/sample_photo.png');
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

  /// Total jarak gulir vertikal di dalam panel; 0 berarti isi muat penuh.
  double verticalScrollExtent(WidgetTester t) {
    final finder = find.descendant(
      of: find.byKey(const ValueKey('panelContent')),
      matching: find.byType(Scrollable),
    );
    var extent = 0.0;
    for (final element in finder.evaluate()) {
      final state = (element as StatefulElement).state as ScrollableState;
      if (state.position.axis == Axis.vertical) {
        extent += state.position.maxScrollExtent;
      }
    }
    return extent;
  }

  /// Jarak dari widget terakhir panel ke dasar panel.
  double bottomGap(WidgetTester t, Finder lastChild) {
    final panel = t.getRect(find.byKey(const ValueKey('panelContent')));
    return panel.bottom - t.getRect(lastChild).bottom;
  }

  void phone(WidgetTester t, {double width = 390, double height = 844}) {
    t.view.physicalSize = Size(width, height);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
  }

  testWidgets('tinggi panel konstan per tool, tidak berubah saat foto dipilih',
      (t) async {
    // FotoToolBar's five labels already overflow horizontally in the
    // square-glyph test font at 390 (horizontal, not this panel's height),
    // so the selected state is only pumped at 480.
    for (final size in const [Size(390, 844), Size(480, 960)]) {
      phone(t, width: size.width, height: size.height);
      for (final tool in EditorTool.values) {
        await pump(t, tool);
        final empty = panelHeight(t);
        expect(t.takeException(), isNull, reason: '$tool ${size.width} kosong');
        if (size.width < 480) continue;
        await pump(t, tool, withPhoto: true);
        expect(
          t.takeException(),
          isNull,
          reason: '$tool ${size.width} berfoto',
        );
        expect(
          panelHeight(t),
          equals(empty),
          reason: '$tool ${size.width} tinggi berubah saat foto dipilih',
        );
      }
    }
  });

  testWidgets('isi panel muat di tinggi tetapnya tanpa menggulung', (t) async {
    phone(t);
    for (final tool in EditorTool.values) {
      await pump(t, tool);
      expect(
        verticalScrollExtent(t),
        closeTo(0, 0.5),
        reason: '$tool kosong: isi lebih tinggi dari panel',
      );
    }
    // 480 wide: FotoToolBar already overflows horizontally at 390 in the
    // square-glyph test font, which is unrelated to this panel's height.
    phone(t, width: 480, height: 960);
    for (final tool in EditorTool.values) {
      await pump(t, tool, withPhoto: true);
      expect(
        verticalScrollExtent(t),
        closeTo(0, 0.5),
        reason: '$tool berfoto: isi lebih tinggi dari panel',
      );
    }
  });

  testWidgets('bingkai mengecil saat layout tanpa caption', (t) async {
    phone(t);
    await pump(t, EditorTool.bingkai);
    final withCaption = panelHeight(t);
    expect(withCaption, equals(371));
    expect(t.takeException(), isNull);
    expect(verticalScrollExtent(t), closeTo(0, 0.5));
    // Baris terakhir menempel di bawah: hanya padding bawah 12.
    expect(bottomGap(t, find.byType(ColorSectionRow).last), closeTo(12, 1));

    // grid_pair_2 tidak punya caption, jadi baris warna tanggal tidak dirender.
    await pump(t, EditorTool.bingkai, templateId: 'grid_pair_2');
    expect(panelHeight(t), equals(284));
    expect(t.takeException(), isNull);
    expect(verticalScrollExtent(t), closeTo(0, 0.5));
    expect(bottomGap(t, find.byType(ColorSectionRow).last), closeTo(12, 1));
  });

  testWidgets('teks memendek saat toggle show dimatikan', (t) async {
    phone(t);
    final c = await pump(t, EditorTool.teks);
    final shown = panelHeight(t);
    expect(shown, equals(198));
    expect(t.takeException(), isNull);

    c.setShowCaption(false);
    await t.pump();
    // Isi 91 dipangkas ke tinggi minimum panel 96.
    expect(panelHeight(t), equals(96));
    expect(t.takeException(), isNull);
    expect(verticalScrollExtent(t), closeTo(0, 0.5));
    expect(bottomGap(t, find.byType(ToggleRow).last), closeTo(17, 1));
  });

  testWidgets('pilihan kategori bingkai diingat saat ganti tool', (t) async {
    phone(t);
    await pump(t, EditorTool.bingkai);

    await t.tap(find.byKey(const ValueKey('skinCategoryButton')));
    await t.pumpAndSettle();
    // Batik ada di baris ke-4 sheet, di luar viewport: gulir dulu.
    final batik = find.byKey(const ValueKey('skinCategoryRow_batik'));
    await t.ensureVisible(batik);
    await t.pumpAndSettle();
    await t.tap(batik);
    await t.pumpAndSettle();

    expect(find.text('Batik'), findsOneWidget);
    expect(
      t.widget<SkinCarousel>(find.byType(SkinCarousel)).skins.length,
      equals(4),
    );

    await t.tap(find.byIcon(Icons.image_outlined));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.crop_original));
    await t.pumpAndSettle();

    // Filter bertahan selama editor terbuka; tidak kembali ke 'All'.
    expect(find.text('Batik'), findsOneWidget);
    expect(find.text('All'), findsNothing);
    expect(
      t.widget<SkinCarousel>(find.byType(SkinCarousel)).skins.length,
      equals(4),
    );
  });
}
