import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:boothforyou/core/catalogue/models.dart';
import 'package:boothforyou/features/editor/panels/common/skin_thumb_mini.dart';
import 'package:boothforyou/features/editor/editor_controller.dart';
import 'package:boothforyou/features/editor/panels/common/color_section_row.dart';
import 'package:boothforyou/features/editor/panels/skin_carousel.dart';
import 'package:boothforyou/features/editor/panels/skin_carousel_tile.dart';
import 'package:boothforyou/widgets/canvas/plus_mark.dart';

/// Bingkai carousel tiles: 79x99 with the skin cover-cropped inside, no
/// empty-slot chrome (the original letterboxes nothing and draws no plus).
void main() {
  late LayoutTemplate layout;
  late List<SkinDef> skins;

  setUpAll(() {
    final tpl =
        jsonDecode(File('assets/templates/templates.json').readAsStringSync())
            as Map<String, dynamic>;
    final themes = jsonDecode(
            File('assets/templates/skins/themes.json').readAsStringSync())
        as Map<String, dynamic>;
    layout = LayoutTemplate.fromJson((tpl['templates'] as List).firstWhere(
        (e) => (e as Map<String, dynamic>)['id'] == 'strip_classic_3')
        as Map<String, dynamic>);
    skins = [
      for (final e in (themes['skins'] as List))
        SkinDef.fromJson(e as Map<String, dynamic>),
    ].where((s) => s.id == 'ugly_sweater').toList();
    skins.insert(
      0,
      SkinDef.fromJson({
        'id': 'plain',
        'name': 'Plain',
        'theme': 'basic',
        'isPro': false,
      }),
    );
  });

  testWidgets('picker mini contains the whole skin in the tile', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SkinCarousel(
          skins: skins,
          activeSkinId: 'plain',
          layout: layout,
          onPickSkin: (_) {},
        ),
      ),
    ));
    await tester.pump();

    expect(tester.getSize(find.byType(SkinThumbMini).first),
        const Size(70, 88),
        reason: 'content box measured on the original 480x1080 panel');
    expect(
        tester.getSize(find.byType(SkinCarouselTile).first).width, 74,
        reason: 'tile box measured on the original panel');
    expect(find.byType(PlusMark), findsNothing,
        reason: 'empty-slot chrome is not drawn in the tile');
  });

  testWidgets('colour row scrolls the full palette and marks the applied chip',
      (tester) async {
    final colors = <Color>[
      const Color(0xFFB3202C),
      ...EditorController.bgPalette.where((c) => c != const Color(0xFFB3202C)),
    ];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 360,
            child: ColorSectionRow(
              title: 'Latar',
              colors: colors,
              selected: colors[3],
              onPick: (_) {},
            ),
          ),
        ),
      ),
    ));
    expect(colors, hasLength(24));
    expect(find.byType(ListView), findsOneWidget);
    expect(tester.widget<ListView>(find.byType(ListView)).scrollDirection,
        Axis.horizontal);
    expect(find.byIcon(Icons.check), findsOneWidget);
    final position =
        tester.state<ScrollableState>(find.byType(Scrollable)).position;
    expect(position.maxScrollExtent, greaterThan(0),
        reason: '24 chips overflow a 360 dp row, so it must scroll');
    expect(position.pixels, 0);
    await tester.drag(find.byType(ListView), const Offset(-120, 0));
    await tester.pump();
    expect(position.pixels, greaterThan(0));
  });
}
