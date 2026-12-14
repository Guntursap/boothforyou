import 'package:boothforyou/core/catalogue/models.dart';
import 'package:boothforyou/features/editor/panels/skin_panel.dart';
import 'package:boothforyou/features/editor/panels/skin_theme_label.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Baris chip kategori di panel Bingkai: label, seleksi, dan tap.
void main() {
  LayoutTemplate layout() => LayoutTemplate.fromJson(const {
        'id': 't',
        'name': 'T',
        'canvas': {'width': 600, 'height': 1800},
        'slots': [
          {'x': 40, 'y': 200, 'width': 520, 'height': 300}
        ],
        'layers': <dynamic>[],
      });

  SkinDef skin(String id, String theme) =>
      SkinDef.fromJson({'id': id, 'name': id, 'theme': theme});

  testWidgets('chip memakai label theme dan meneruskan pilihan', (t) async {
    final skins = [
      skin('batik_a', 'batik'),
      skin('batik_b', 'batik'),
      skin('holiday_a', 'holiday'),
    ];
    String? picked;
    await t.pumpWidget(MaterialApp(
      locale: const Locale('id'),
      supportedLocales: const [Locale('id')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Scaffold(
        body: SizedBox(
          height: 400,
          child: SkinPanel(
            skins: skins,
            themes: const ['all', 'batik', 'holiday'],
            selectedTheme: 'all',
            onPickTheme: (v) => picked = v,
            activeSkinId: 'batik_a',
            layout: layout(),
            bgOptions: const [Color(0xFFFFFFFF)],
            bgSelected: null,
            dateOptions: const [Color(0xFFFFFFFF)],
            dateSelected: null,
            captionPreview: '1 Jan 2026',
            captionPreviewColor: null,
            onPickSkin: (_) {},
            onPickBackground: (_) {},
            onPickCaptionColor: (_) {},
          ),
        ),
      ),
    ));

    expect(find.text('Semua'), findsOneWidget);
    expect(find.text('Batik'), findsOneWidget);
    expect(find.text('Holiday'), findsOneWidget);

    await t.tap(find.text('Batik'));
    expect(picked, 'batik');

    expect(skinThemeLabel('newyear'), 'New Year');
    expect(skinThemeLabel('photobox'), 'Photobox');
    expect(skinThemeLabel('kpop'), 'K-Pop');
    expect(skinThemeLabel('thanksgiving'), 'Thanksgiving');
    expect(skinThemeLabel(''), '');
  });
}
