import 'package:boothforyou/core/catalogue/catalogue_repository.dart';
import 'package:boothforyou/core/env/app_env.dart';
import 'package:boothforyou/data/models/project.dart';
import 'package:boothforyou/data/providers/app_providers.dart';
import 'package:boothforyou/data/repositories/project_store.dart';
import 'package:boothforyou/data/services/preferences_service.dart';
import 'package:boothforyou/features/home/home_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Home tanpa banner event; FAB hanya saat ada proyek.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Catalogue bundled;
  setUpAll(() async => bundled = await loadCatalogue());

  Future<void> pump(WidgetTester t, List<Project> seed) async {
    // Promo sheet ditandai sudah dilihat supaya bottom sheet tidak ikut
    // muncul: test ini soal banner + FAB, bukan promo.
    SharedPreferences.setMockInitialValues({
      'seen_promos': [for (final e in bundled.events) e.id],
    });
    final prefs = PreferencesService(await SharedPreferences.getInstance());
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          envProvider.overrideWithValue(const AppEnv(
            sentryDsn: '',
            sentryTracesRate: 0,
            debugOverlay: false,
          )),
          prefsServiceProvider.overrideWithValue(prefs),
          catalogueProvider.overrideWith((ref) async => bundled),
          projectStoreProvider.overrideWithValue(MemoryProjectStore(seed)),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
  }

  testWidgets('empty projects: no FAB, empty-state action present',
      (t) async {
    await pump(t, const []);
    expect(find.byKey(const ValueKey('homeNewProjectFab')), findsNothing);
    expect(find.text('+ New project'), findsOneWidget);
  });

  testWidgets('projects present: FAB shown, no promo banner', (t) async {
    final p = Project.create(
      name: 'A',
      templateId: 'strip_duo_2',
      existingCount: 0,
    );
    await pump(t, [p]);
    final fab = find.byKey(const ValueKey('homeNewProjectFab'));
    expect(fab, findsOneWidget);
    expect(t.getSize(fab).height, 56);
    expect(
      find.descendant(of: fab, matching: find.byIcon(Icons.add)),
      findsOneWidget,
    );
    // Subtitle hanya dirender banner promo (sheet pakai title+body).
    final event = bundled.activeEvent(DateTime.now());
    if (event != null) {
      expect(find.text(event.subtitleIn('en')), findsNothing);
    }
  });
}
