import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/catalogue/catalogue_repository.dart';
import '../../core/env/app_env.dart';
import '../../l10n/strings.dart';
import '../services/preferences_service.dart';

/// State backbone for the rebuild (locale, onboarding gates, export
/// presets); screens stay thin.
final envProvider =
    Provider<AppEnv>((_) => throw UnimplementedError('override in main'));

final sharedPrefsProvider = Provider<SharedPreferences>(
    (_) => throw UnimplementedError('override in main'));

final prefsServiceProvider = Provider<PreferencesService>(
    (_) => throw UnimplementedError('override in main'));

/// Seeded mutable state (Riverpod 3 has no StateProvider). Main overrides
/// the seed from disk; screens mutate via `.notifier`.
class Seed<T> extends Notifier<T> {
  Seed(this._initial);
  final T _initial;

  @override
  T build() => _initial;

  // ignore: avoid_setters_without_getters
  set value(T v) => state = v;
}

/// BCP-47 code the UI renders in; 'system' is never stored here.
final localeCodeProvider =
    NotifierProvider<Seed<String>, String>(() => Seed('id'));

/// Raw preference: 'system' or a BCP-47 code.
final rawLocaleProvider =
    NotifierProvider<Seed<String>, String>(() => Seed('id'));

/// Device language if we ship it, else English.
String resolveLocale(String raw) {
  if (raw != 'system') return raw;
  final code =
      PlatformDispatcher.instance.locale.languageCode;
  return appLocales.contains(code) ? code : 'en';
}

final languageChosenProvider =
    NotifierProvider<Seed<bool>, bool>(() => Seed(false));

final onboardingDoneProvider =
    NotifierProvider<Seed<bool>, bool>(() => Seed(false));
/// 'jpg' or 'png'.
final exportFormatProvider =
    NotifierProvider<Seed<String>, String>(() => Seed('jpg'));

/// 'medsos', 'full', 'strip' or 'photo'.
final exportSizeProvider =
    NotifierProvider<Seed<String>, String>(() => Seed('medsos'));

/// 'system', 'light' or 'dark'.
final themeModeProvider =
    NotifierProvider<Seed<String>, String>(() => Seed('dark'));

/// Single-flight catalogue (bundled + remote overlay). Semua screen
/// watch ini, bukan `loadCatalogue()` sendiri. Refresh paksa:
/// `ref.invalidate(catalogueProvider)`.
final catalogueProvider = FutureProvider<Catalogue>((ref) {
  final env = ref.watch(envProvider);
  return loadCatalogue(catalogUrl: env.catalogUrl);
});
