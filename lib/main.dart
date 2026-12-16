import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/env/app_env.dart';
import 'core/special/anniversary.dart';
import 'core/update/update_controller.dart';
import 'core/update/update_debug.dart';
import 'data/providers/app_providers.dart';
import 'data/services/preferences_service.dart';
import 'preview_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    // .env opsional saat dev; default kode dipakai.
  }
  final env = AppEnv.fromDotEnv();
  final prefs = await SharedPreferences.getInstance();
  final svc = PreferencesService(prefs);

  if (env.sentryDsn.isEmpty) {
    _run(env, svc, prefs);
  } else {
    await SentryFlutter.init((o) {
      o.dsn = env.sentryDsn;
      o.tracesSampleRate = env.sentryTracesRate;
    }, appRunner: () => _run(env, svc, prefs));
  }
}

void _run(AppEnv env, PreferencesService svc, SharedPreferences prefs) {
  // Debug alur onboarding: `--dart-define=FORCE_ONBOARDING=true` mengabaikan
  // flag di disk, jadi tiap hot restart mulai dari /language lagi.
  const forceOnboarding = bool.fromEnvironment('FORCE_ONBOARDING');
  if (const bool.fromEnvironment('PREVIEW')) {
    runApp(
      ProviderScope(
        overrides: [envProvider.overrideWithValue(env)],
        child: const PreviewApp(),
      ),
    );
    return;
  }
  runApp(
    ProviderScope(
      overrides: [
        envProvider.overrideWithValue(env),
        sharedPrefsProvider.overrideWithValue(prefs),
        prefsServiceProvider.overrideWithValue(svc),
        localeCodeProvider.overrideWith(
          () => Seed(resolveLocale(svc.languageCode)),
        ),
        rawLocaleProvider.overrideWith(() => Seed(svc.languageCode)),
        exportFormatProvider.overrideWith(() => Seed(svc.exportFormat)),
        exportSizeProvider.overrideWith(() => Seed(svc.exportSize)),
        themeModeProvider.overrideWith(() => Seed(svc.themeMode)),
        specialAnniversaryProvider.overrideWith(
          () => Seed(parseIsoDay(svc.specialAnniversary)),
        ),
        specialPinProvider.overrideWith(() => Seed(svc.specialPin)),
        specialMessageProvider.overrideWith(() => Seed(svc.specialMessage)),
        specialUnlockedProvider.overrideWith(() => Seed(svc.specialUnlocked)),
        languageChosenProvider.overrideWith(
          () => Seed(forceOnboarding ? false : svc.languageChosen),
        ),
        onboardingDoneProvider.overrideWith(
          () => Seed(forceOnboarding ? false : svc.onboardingDone),
        ),
        // Debug UI update tanpa GitHub: `--dart-define=UPDATE_DEBUG=found`
        // (lihat lib/core/update/update_debug.dart). Kosong = normal.
        if (debugUpdatePhase.isNotEmpty) ...[
          appUpdateSupportedProvider.overrideWithValue(true),
          appUpdateControllerProvider
              .overrideWith(() => DebugUpdateController(debugUpdatePhase)),
        ],
      ],
      child: const BoothForYouApp(),
    ),
  );
}
