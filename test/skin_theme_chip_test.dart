import 'package:boothforyou/core/catalogue/catalogue_repository.dart';
import 'package:boothforyou/core/catalogue/models.dart';
import 'package:boothforyou/features/editor/panels/skin_panel.dart';
import 'package:boothforyou/features/editor/panels/skin_theme_label.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Tombol kategori di panel Bingkai: label, sheet semua theme + jumlah, dan
/// tap yang meneruskan pilihan.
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

  testWidgets('tombol membuka sheet kategori dan meneruskan pilihan',
      (t) async {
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
            themeCounts: const {'all': 3, 'batik': 2, 'holiday': 1},
            remoteCount: 0,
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
    expect(find.text('Batik'), findsNothing);

    await t.tap(find.byKey(const ValueKey('skinCategoryButton')));
    await t.pumpAndSettle();

    // Baris sheet: label + jumlah terpisah, bukan lagi teks 'label · jumlah'.
    Finder inRow(String id, String text) => find.descendant(
          of: find.byKey(ValueKey('skinCategoryRow_$id')),
          matching: find.text(text),
        );
    expect(inRow('all', 'Semua'), findsOneWidget);
    expect(inRow('all', '3'), findsOneWidget);
    expect(inRow('batik', 'Batik'), findsOneWidget);
    expect(inRow('batik', '2'), findsOneWidget);
    expect(inRow('holiday', 'Holiday'), findsOneWidget);
    expect(inRow('holiday', '1'), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('skinCategoryRow_batik')));
    await t.pumpAndSettle();

    expect(picked, 'batik');
    expect(find.byKey(const ValueKey('skinCategoryRow_batik')), findsNothing);

    expect(skinThemeLabel('newyear'), 'New Year');
    expect(skinThemeLabel('photobox'), 'Photobox');
    expect(skinThemeLabel('kpop'), 'K-Pop');
    expect(skinThemeLabel('thanksgiving'), 'Thanksgiving');
    expect(skinThemeLabel(''), '');
  });

  testWidgets('filter unduhan hanya tampil saat ada skin remote', (t) async {
    String? picked;
    Widget panel(int remoteCount) => MaterialApp(
          locale: const Locale('id'),
          supportedLocales: const [Locale('id')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(
            body: SizedBox(
              height: 400,
              child: SkinPanel(
                skins: [skin('batik_a', 'batik'), skin('plain', 'basic')],
                themes: const ['all', 'batik', 'basic'],
                themeCounts: const {'all': 2, 'batik': 1, 'basic': 1},
                remoteCount: remoteCount,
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
        );

    await t.pumpWidget(panel(0));
    await t.tap(find.byKey(const ValueKey('skinCategoryButton')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('skinCategoryRow_downloaded')), findsNothing);
    // Tombol tutup menutup sheet tanpa memilih.
    await t.tap(find.byKey(const ValueKey('skinCategoryClose')));
    await t.pumpAndSettle();
    expect(picked, isNull);
    expect(find.byKey(const ValueKey('skinCategoryRow_all')), findsNothing);

    await t.pumpWidget(panel(1));
    await t.tap(find.byKey(const ValueKey('skinCategoryButton')));
    await t.pumpAndSettle();
    final downloaded =
        find.byKey(const ValueKey('skinCategoryRow_downloaded'));
    expect(downloaded, findsOneWidget);
    expect(
      find.descendant(of: downloaded, matching: find.text('Unduhan')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: downloaded, matching: find.text('1')),
      findsOneWidget,
    );
    await t.tap(downloaded);
    await t.pumpAndSettle();
    expect(picked, downloadedSkinFilterId);
  });
}
