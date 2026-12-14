import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/catalogue/catalogue_repository.dart';
import '../../core/catalogue/skin_cache.dart';
import '../../core/catalogue/skin_sync.dart';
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

/// Single-flight bundled catalogue + skin unduhan dari cache disk. Semua
/// screen watch ini, bukan `loadCatalogue()` sendiri. Refresh paksa:
/// `ref.invalidate(catalogueProvider)`.
///
/// Tanpa `SKINS_API_BASE` fitur mati sepenuhnya: cache tidak dibaca, jadi
/// app kembali ke 94 skin bundled walau aset unduhan masih di disk.
final catalogueProvider = FutureProvider<Catalogue>((ref) async {
  final base = ref.watch(envProvider).skinsApiBase;
  if (base.isEmpty) return loadCatalogue();
  final cached = await ref.watch(skinCacheProvider).cachedSkins();
  return loadCatalogue(extraSkins: cached);
});

final skinCacheProvider = Provider<SkinCache>((_) => SkinCache.instance);

/// Unduh manifest + aset skin sekali per start; no-op saat
/// `SKINS_API_BASE` kosong (fitur mati).
final skinSyncProvider = FutureProvider<void>((ref) async {
  final base = ref.watch(envProvider).skinsApiBase;
  if (base.isEmpty) return;
  final sync = SkinSync(base: base, cache: ref.watch(skinCacheProvider));
  try {
    if (await sync.run()) ref.invalidate(catalogueProvider);
  } finally {
    sync.close();
  }
});
