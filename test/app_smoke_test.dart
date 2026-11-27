import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:boothforyou/app.dart';
import 'package:boothforyou/core/env/app_env.dart';
import 'package:boothforyou/data/providers/app_providers.dart';
import 'package:boothforyou/data/services/preferences_service.dart';
import 'package:boothforyou/features/onboarding/language_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Boot smoke: app builds to the language gate without crash.
void main() {
  testWidgets('boots to language gate', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    const env = AppEnv(
      catalogUrl: '',
      sentryDsn: '',
      sentryTracesRate: 0,
      debugOverlay: false,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          envProvider.overrideWithValue(env),
          sharedPrefsProvider.overrideWithValue(prefs),
          prefsServiceProvider
              .overrideWithValue(PreferencesService(prefs)),
          localeCodeProvider
              .overrideWith(() => Seed(resolveLocale('id'))),
          rawLocaleProvider.overrideWith(() => Seed('id')),
          exportFormatProvider.overrideWith(() => Seed('jpg')),
          exportSizeProvider.overrideWith(() => Seed('medsos')),
          themeModeProvider.overrideWith(() => Seed('dark')),
          languageChosenProvider.overrideWith(() => Seed(false)),
          onboardingDoneProvider
              .overrideWith(() => Seed(false)),
        ],
        child: const BoothForYouApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LanguageScreen), findsOneWidget);
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
