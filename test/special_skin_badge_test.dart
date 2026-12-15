import 'package:boothforyou/core/catalogue/catalogue_repository.dart';
import 'package:boothforyou/core/catalogue/models.dart';
import 'package:boothforyou/core/env/app_env.dart';
import 'package:boothforyou/core/special/anniversary.dart';
import 'package:boothforyou/data/providers/app_providers.dart';
import 'package:boothforyou/data/services/preferences_service.dart';
import 'package:boothforyou/features/editor/panels/layout/layout_tile.dart';
import 'package:boothforyou/features/editor/panels/skin_carousel.dart';
import 'package:boothforyou/features/editor/picker/picker_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  SkinDef skin(String id) =>
      SkinDef.fromJson({'id': id, 'name': id, 'theme': 'basic'});

  testWidgets('skin terkunci menampilkan gembok, skin biasa tidak',
      (t) async {
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SkinCarousel(
          skins: [skin('batik_a'), skin('plain')],
          activeSkinId: 'plain',
          layout: layout(),
          lockedSkinIds: const {'batik_a'},
          onPickSkin: (_) {},
        ),
      ),
    ));
    await t.pump();

    expect(find.byIcon(Icons.lock), findsOneWidget);
    final lock = t.widget<Icon>(find.byIcon(Icons.lock));
    expect(lock.size, 11);
  });

  testWidgets('picker mengunci template non-siap-pakai, siap pakai terbuka',
      (t) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final cat = await t.runAsync(loadCatalogue);
    SharedPreferences.setMockInitialValues({});
    final sp = await SharedPreferences.getInstance();
    final prefs = PreferencesService(sp);
    const env = AppEnv(
      sentryDsn: '',
      sentryTracesRate: 0,
      debugOverlay: false,
    );

    Future<void> pump(LayoutTemplate tmpl, SkinDef sk) => t.pumpWidget(
          ProviderScope(
            overrides: [
              envProvider.overrideWithValue(env),
              sharedPrefsProvider.overrideWithValue(sp),
              prefsServiceProvider.overrideWithValue(prefs),
              specialPinProvider.overrideWith(() => Seed('1430')),
            ],
            child: MaterialApp(
              locale: const Locale('id'),
              supportedLocales: const [Locale('id')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: Scaffold(
                body: SizedBox(
                  width: 200,
                  height: 300,
                  child: PickerCard(
                    template: tmpl,
                    catalogue: cat!,
                    env: env,
                    skin: sk,
                    titleOverride: sk.name,
                  ),
                ),
              ),
            ),
          ),
        );

    final ready = cat!.templateById(readyTemplateId)!;
    await pump(ready, skin('soft_dots'));
    expect(find.byIcon(Icons.lock), findsNothing);

    await pump(cat.templateById('strip_duo_2')!, skin('plain'));
    expect(find.byIcon(Icons.lock), findsOneWidget);
    await t.tap(find.byType(PickerCard));
    await t.pumpAndSettle();
    expect(find.text('Untukmu'), findsOneWidget);
  });

  testWidgets('layout non-siap-pakai menampilkan gembok', (t) async {
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: LayoutTile(
          template: layout(),
          active: false,
          locked: true,
          onTap: () {},
        ),
      ),
    ));
    await t.pump();
    expect(find.byIcon(Icons.lock), findsOneWidget);
  });
}
