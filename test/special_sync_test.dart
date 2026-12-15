import 'dart:convert';

import 'package:boothforyou/core/env/app_env.dart';
import 'package:boothforyou/core/special/special_sync.dart';
import 'package:boothforyou/data/providers/app_providers.dart';
import 'package:boothforyou/data/services/preferences_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  MockClient client(Object body, {int status = 200}) =>
      MockClient((req) async => http.Response(
            body is String ? body : jsonEncode(body),
            status,
            headers: {'content-type': 'application/json'},
          ));

  test('parse menerima semua field dan menormalkan tanggal/PIN', () {
    final cfg = SpecialConfig.parse({
      'anniversary': '2026-02-14',
      'pin': '1430',
      'message': 'Selamat hari kasih sayang',
    });
    expect(cfg.hasAnniversary, isTrue);
    expect(cfg.anniversary, '2026-02-14');
    expect(cfg.hasPin, isTrue);
    expect(cfg.pin, '1430');
    expect(cfg.hasMessage, isTrue);
    expect(cfg.message, 'Selamat hari kasih sayang');
    expect(cfg.isEmpty, isFalse);

    final numPin = SpecialConfig.parse({'pin': 1430});
    expect(numPin.pin, '1430');
  });

  test('field tidak ada = tetap, null/empty = hapus, invalid = abaikan', () {
    final partial = SpecialConfig.parse({'message': 'halo'});
    expect(partial.hasAnniversary, isFalse);
    expect(partial.hasPin, isFalse);
    expect(partial.hasMessage, isTrue);

    final cleared = SpecialConfig.parse({
      'anniversary': null,
      'pin': '',
      'message': null,
    });
    expect(cleared.hasAnniversary, isTrue);
    expect(cleared.anniversary, '');
    expect(cleared.hasPin, isTrue);
    expect(cleared.pin, '');
    expect(cleared.hasMessage, isTrue);
    expect(cleared.message, '');

    final bad = SpecialConfig.parse({
      'anniversary': '2026-02-30',
      'pin': 'abc',
    });
    expect(bad.hasAnniversary, isFalse);
    expect(bad.hasPin, isFalse);
    expect(bad.isEmpty, isTrue);
  });

  test('fetch GET /v1/special, gagal/non-200/invalid/base kosong → null', () async {
    Uri? seen;
    final ok = SpecialSync(
      base: 'http://api.test',
      client: MockClient((req) async {
        seen = req.url;
        return http.Response(
          jsonEncode({
            'anniversary': '2026-02-14',
            'pin': '1430',
            'message': 'hai',
          }),
          200,
        );
      }),
    );
    addTearDown(ok.close);
    final cfg = await ok.fetch();
    expect(seen.toString(), 'http://api.test/v1/special');
    expect(cfg, isNotNull);
    expect(cfg!.pin, '1430');

    for (final c in [
      client('boom', status: 500),
      client('bukan json'),
      client({'unknown': 1}),
    ]) {
      final s = SpecialSync(base: 'http://api.test', client: c);
      addTearDown(s.close);
      expect(await s.fetch(), isNull);
    }

    final off = SpecialSync(base: '', client: client({}));
    addTearDown(off.close);
    expect(await off.fetch(), isNull);
  });

  test('poll provider menerapkan config API ke prefs dan provider', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({
      'special_anniversary': '2026-01-01',
      'special_pin': '1111',
      'special_unlocked': true,
      'special_message': 'lama',
    });
    final sp = await SharedPreferences.getInstance();
    final prefs = PreferencesService(sp);
    final container = ProviderContainer(overrides: [
      envProvider.overrideWithValue(const AppEnv(
        sentryDsn: '',
        sentryTracesRate: 0,
        debugOverlay: false,
        skinsApiBase: 'http://api.test',
      )),
      sharedPrefsProvider.overrideWithValue(sp),
      prefsServiceProvider.overrideWithValue(prefs),
      specialHttpClientProvider.overrideWithValue(MockClient((req) async {
        expect(req.url.toString(), 'http://api.test/v1/special');
        return http.Response(
          jsonEncode({
            'anniversary': '2026-02-14',
            'pin': '1430',
            'message': 'baru',
          }),
          200,
        );
      })),
    ]);
    addTearDown(container.dispose);

    container.read(specialSyncProvider);
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(Duration.zero);
      if (container.read(specialPinProvider) == '1430') break;
    }

    expect(container.read(specialAnniversaryProvider), DateTime(2026, 2, 14));
    expect(container.read(specialPinProvider), '1430');
    expect(container.read(specialMessageProvider), 'baru');
    // PIN berubah dari API → harus dikunci ulang.
    expect(container.read(specialUnlockedProvider), isFalse);
    expect(prefs.specialAnniversary, '2026-02-14');
    expect(prefs.specialPin, '1430');
    expect(prefs.specialMessage, 'baru');
    expect(prefs.specialUnlocked, isFalse);
  });
}
