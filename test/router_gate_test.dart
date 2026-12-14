import 'package:boothforyou/app.dart';
import 'package:boothforyou/core/catalogue/catalogue_repository.dart';
import 'package:boothforyou/core/env/app_env.dart';
import 'package:boothforyou/data/providers/app_providers.dart';
import 'package:boothforyou/data/services/preferences_service.dart';
import 'package:boothforyou/features/home/home_screen.dart';
import 'package:boothforyou/features/onboarding/language_screen.dart';
import 'package:boothforyou/features/onboarding/splash_screen.dart';
import 'package:boothforyou/features/onboarding/welcome_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Regresi: splash sekali per proses. `routerProvider` dulu ikut dibangun
/// ulang saat gate onboarding berubah, jadi `initialLocation: '/splash'`
/// tampil lagi setelah pilih bahasa dan setelah "Mulai".
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Catalogue cat;

  setUpAll(() async {
    final bundled = await loadCatalogue();
    // Tanpa event: promo musiman mengikuti tanggal sistem, tidak boleh
    // menentukan hasil tes.
    cat = Catalogue(
      templates: bundled.templates,
      skins: bundled.skins,
      filters: bundled.filters,
      events: const [],
      aliases: bundled.aliases,
    );
  });

  Future<void> boot(
    WidgetTester tester, {
    bool languageChosen = false,
    bool onboardingDone = false,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    const env = AppEnv(
      sentryDsn: '',
      sentryTracesRate: 0,
      debugOverlay: false,
    );
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    // Font test menggambar tiap glif selebar fontSize, jadi teks id (mis.
    // "+ Proyek baru") melebihi tombol 260 px di tema app. Perkecil skala
    // teks: yang diuji di sini alur rute, bukan layout.
    tester.platformDispatcher.textScaleFactorTestValue = 0.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          envProvider.overrideWithValue(env),
          sharedPrefsProvider.overrideWithValue(prefs),
          prefsServiceProvider.overrideWithValue(PreferencesService(prefs)),
          localeCodeProvider.overrideWith(() => Seed(resolveLocale('id'))),
          rawLocaleProvider.overrideWith(() => Seed('id')),
          exportFormatProvider.overrideWith(() => Seed('jpg')),
          exportSizeProvider.overrideWith(() => Seed('medsos')),
          themeModeProvider.overrideWith(() => Seed('dark')),
          languageChosenProvider.overrideWith(() => Seed(languageChosen)),
          onboardingDoneProvider.overrideWith(() => Seed(onboardingDone)),
          catalogueProvider.overrideWith((ref) => cat),
        ],
        child: const BoothForYouApp(),
      ),
    );
    // Lewati splash (2,6 dtk) seperti cold start sungguhan.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  }

  // Dua frame pendek: cukup untuk navigasi, jauh di bawah durasi splash
  // 2,6 dtk — splash yang muncul lagi tetap terlihat di sini.
  Future<void> shortPump(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('splash sekali: bahasa -> onboarding -> home', (tester) async {
    await boot(tester);
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(LanguageScreen), findsOneWidget);

    await tester.tap(find.text('Bahasa Indonesia').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjut →'));
    await shortPump(tester);
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mulai'));
    await shortPump(tester);
    expect(find.byType(SplashScreen), findsNothing);
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('cold start selesai onboarding: splash sekali lagi ke home',
      (tester) async {
    await boot(tester, languageChosen: true, onboardingDone: true);
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });
}
