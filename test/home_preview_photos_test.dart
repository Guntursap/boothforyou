import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:boothforyou/core/catalogue/catalogue_repository.dart';
import 'package:boothforyou/core/env/app_env.dart';
import 'package:boothforyou/core/filter/lut_filter.dart';
import 'package:boothforyou/core/render/photo_adjust.dart';
import 'package:boothforyou/data/models/project.dart';
import 'package:boothforyou/data/models/project_look.dart';
import 'package:boothforyou/data/providers/app_providers.dart';
import 'package:boothforyou/data/repositories/project_photos.dart';
import 'package:boothforyou/data/repositories/project_slot_photos.dart';
import 'package:boothforyou/data/repositories/project_store.dart';
import 'package:boothforyou/data/services/preferences_service.dart';
import 'package:boothforyou/features/home/home_screen.dart';
import 'package:boothforyou/features/home/widgets/project_preview.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8DwHwAFAAH/'
  'q842iQAAAABJRU5ErkJggg==',
);

const _env = AppEnv(sentryDsn: '', sentryTracesRate: 0, debugOverlay: false);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Catalogue bundled;
  late Directory tmp;
  late ProjectPhotos photos;

  setUpAll(() async => bundled = await loadCatalogue());
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('home_preview');
    photos = ProjectPhotos(Directory('${tmp.path}/projects'));
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  Future<void> pumpHome(
      WidgetTester t, List<Project> seed, Completer<ProjectPhotos> gate) async {
    // Promo sheet ditandai sudah dilihat: test ini soal tile, bukan promo.
    SharedPreferences.setMockInitialValues({
      'seen_promos': [for (final e in bundled.events) e.id],
    });
    final prefs = PreferencesService(await SharedPreferences.getInstance());
    await t.pumpWidget(ProviderScope(
      overrides: [
        envProvider.overrideWithValue(_env),
        prefsServiceProvider.overrideWithValue(prefs),
        catalogueProvider.overrideWith((ref) async => bundled),
        projectStoreProvider.overrideWithValue(MemoryProjectStore(seed)),
        projectPhotosProvider.overrideWith((ref) => gate.future),
      ],
      child: const MaterialApp(home: HomeScreen()),
    ));
    await t.pump();
    await t.pump();
  }

  Project project({
    required String id,
    List<String> names = const [],
    ProjectLook look = ProjectLook.empty,
    int count = 0,
  }) =>
      Project(
        id: id,
        name: 'N',
        templateId: 'strip_duo_2',
        createdAt: DateTime(2026, 1, 1),
        photoCount: count,
        photoNames: names,
        look: look,
      );

  testWidgets('tile shows the edited photo, then drops its spinner',
      (t) async {
    final src = File('${tmp.path}/in.png')..writeAsBytesSync(_png);
    await t.runAsync(() => photos.sync('p1', [src, null]));
    final gate = Completer<ProjectPhotos>();
    await pumpHome(
      t,
      [
        project(
          id: 'p1',
          names: const ['slot0.png', ''],
          count: 1,
          look: const ProjectLook(
            slots: [
              SlotLook(
                filterId: 'noir',
                mirrored: true,
                adjust: PhotoAdjust(brightness: 0.3),
              ),
            ],
            caption: 'Halo',
          ),
        ),
      ],
      gate,
    );

    // Photo store still pending: the tile is covered by its indicator.
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Real file decode needs a real event loop.
    await t.runAsync(() async {
      gate.complete(photos);
      for (var i = 0; i < 100; i++) {
        await t.pump();
        if (find.byType(CircularProgressIndicator).evaluate().isEmpty) break;
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    await t.pump();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(
      find.byWidgetPredicate((w) =>
          w is FilteredPhoto &&
          w.filter.id == 'noir' &&
          w.adjust.brightness == 0.3),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate((w) =>
          w is ProjectPreview &&
          w.captionText == 'Halo' &&
          w.photos.first != null),
      findsOneWidget,
    );
  });

  testWidgets('project without photos renders the skin, no spinner',
      (t) async {
    final gate = Completer<ProjectPhotos>()..complete(photos);
    await pumpHome(t, [project(id: 'p2')], gate);
    await t.pump(const Duration(milliseconds: 50));

    expect(find.byType(FilteredPhoto), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(
      find.byWidgetPredicate((w) => w is ProjectPreview && w.photos.isEmpty),
      findsOneWidget,
    );
  });

  testWidgets('missing slot file renders empty, no spinner', (t) async {
    final gate = Completer<ProjectPhotos>()..complete(photos);
    await pumpHome(
      t,
      [project(id: 'p3', names: const ['slot0.png', ''], count: 1)],
      gate,
    );
    await t.pump(const Duration(milliseconds: 50));

    expect(find.byType(FilteredPhoto), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
