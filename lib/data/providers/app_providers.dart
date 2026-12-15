import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/catalogue/catalogue_repository.dart';
import '../../core/catalogue/skin_cache.dart';
import '../../core/catalogue/skin_sync.dart';
import '../../core/env/app_env.dart';
import '../../core/special/anniversary.dart';
import '../../core/special/special_sync.dart';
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

final specialAnniversaryProvider =
    NotifierProvider<Seed<DateTime?>, DateTime?>(() => Seed(null));
final specialPinProvider =
    NotifierProvider<Seed<String>, String>(() => Seed(''));
final specialMessageProvider =
    NotifierProvider<Seed<String>, String>(() => Seed(''));
final specialUnlockedProvider =
    NotifierProvider<Seed<bool>, bool>(() => Seed(false));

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

/// Client HTTP untuk sync Mode Spesial; bisa di-override di test.
final specialHttpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

/// Long-poll `GET /v1/special/wait`: setiap perubahan dari API langsung
/// diterapkan, tanpa menunggu interval poll. Nilai lokal hanya cache offline.
final specialSyncProvider =
    NotifierProvider<SpecialSyncController, int>(SpecialSyncController.new);

class SpecialSyncController extends Notifier<int> {
  bool _disposed = false;

  @override
  int build() {
    final base = ref.watch(envProvider).skinsApiBase;
    ref.onDispose(() => _disposed = true);
    if (base.isEmpty) return 0;
    final sync = SpecialSync(
      base: base,
      client: ref.read(specialHttpClientProvider),
    );
    _run(sync);
    return 0;
  }

  Future<void> _run(SpecialSync sync) async {
    var version = -1;
    while (!_disposed) {
      SpecialSnapshot? snap;
      try {
        snap = version < 0
            ? await sync.fetch()
            : await sync.wait(since: version) ?? await sync.fetch();
      } catch (_) {
        // Jaringan mati: coba lagi tanpa menghapus cache lokal.
      }
      if (_disposed) return;
      if (snap == null) {
        await Future<void>.delayed(const Duration(seconds: 3));
        continue;
      }
      version = snap.version;
      await _apply(snap.config);
      // Server lama tanpa header versi: fallback polling lambat.
      if (version < 0 && !_disposed) {
        await Future<void>.delayed(const Duration(seconds: 5));
      }
    }
  }

  Future<void> _apply(SpecialConfig cfg) async {
    final prefs = ref.read(prefsServiceProvider);

    final iso = cfg.anniversary == null ? '' : formatIsoDay(cfg.anniversary!);
    if (prefs.specialAnniversary != iso) {
      await prefs.setSpecialAnniversary(iso);
    }
    if (!_disposed && ref.read(specialAnniversaryProvider) != cfg.anniversary) {
      ref.read(specialAnniversaryProvider.notifier).value = cfg.anniversary;
    }

    final pinChanged = prefs.specialPin != cfg.pin;
    if (pinChanged) {
      await prefs.setSpecialPin(cfg.pin);
      if (prefs.specialUnlocked) await prefs.setSpecialUnlocked(false);
      if (!_disposed) {
        ref.read(specialUnlockedProvider.notifier).value = false;
      }
    }
    if (!_disposed && ref.read(specialPinProvider) != cfg.pin) {
      ref.read(specialPinProvider.notifier).value = cfg.pin;
    }

    if (prefs.specialMessage != cfg.message) {
      await prefs.setSpecialMessage(cfg.message);
    }
    if (!_disposed && ref.read(specialMessageProvider) != cfg.message) {
      ref.read(specialMessageProvider.notifier).value = cfg.message;
    }
  }
}
