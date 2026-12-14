import 'package:boothforyou/core/catalogue/catalogue_repository.dart';
import 'package:boothforyou/core/theme/app_theme.dart';
import 'package:boothforyou/data/providers/app_providers.dart';
import 'package:boothforyou/data/services/preferences_service.dart';
import 'package:boothforyou/features/onboarding/welcome_screen.dart';
import 'package:boothforyou/l10n/strings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Onboarding editorial 3 layar: pager, tombol, dan penyelesaian.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Catalogue cat;

  setUpAll(() async {
    cat = await loadCatalogue();
  });

  Future<Widget> app(PreferencesService prefs) async => ProviderScope(
        overrides: [
          prefsServiceProvider.overrideWithValue(prefs),
          catalogueProvider.overrideWith((ref) => cat),
        ],
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(Brightness.dark),
          locale: const Locale('id'),
          supportedLocales: appLocales.map(Locale.new).toList(),
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          routerConfig: GoRouter(
            initialLocation: '/welcome',
            routes: [
              GoRoute(
                path: '/welcome',
                builder: (_, _) => const WelcomeScreen(),
              ),
              GoRoute(
                path: '/home',
                builder: (_, _) =>
                    const Scaffold(body: Text('HOME', textDirection: TextDirection.ltr)),
              ),
            ],
          ),
        ),
      );

  Future<PreferencesService> prefs() async {
    SharedPreferences.setMockInitialValues({});
    return PreferencesService(await SharedPreferences.getInstance());
  }

  double? pageOf(WidgetTester tester) =>
      tester.widget<PageView>(find.byType(PageView)).controller?.page;

  testWidgets('pager 3 halaman, Lanjut pindah, Mulai selesai', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(await app(await prefs()));
    await tester.pumpAndSettle();

    expect(find.byType(PageView), findsOneWidget);
    expect(pageOf(tester), 0);
    expect(find.text('PHOTO'), findsOneWidget);
    // Tema app memaksa FilledButton selebar layar; tombol bar harus tetap
    // intrinsic dan muat di layar (regresi constraint tak hingga).
    expect(tester.takeException(), isNull);
    final bar = tester.getRect(find.byType(FilledButton).first);
    expect(bar.bottom, lessThanOrEqualTo(844));
    expect(bar.width, lessThan(390));

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(pageOf(tester), 1);

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(pageOf(tester), 2);
    expect(find.text('Mulai'), findsOneWidget);

    await tester.tap(find.text('Mulai'));
    await tester.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('desktop: kolom konten dibatasi 560 px', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(await app(await prefs()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final button = tester.getRect(find.byType(FilledButton).first);
    expect(button.width, lessThanOrEqualTo(560));
    expect(button.left, greaterThanOrEqualTo((1440 - 560) / 2 - 1));
    expect(button.right, lessThanOrEqualTo((1440 + 560) / 2 + 1));
  });

  testWidgets('swipe pindah halaman', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(await app(await prefs()));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(PageView), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(pageOf(tester), 1);
  });
}
