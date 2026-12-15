import 'dart:async';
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
  MockClient client(Object body, {int status = 200, String? version}) =>
      MockClient((req) async {
        final headers = {'content-type': 'application/json'};
        if (version != null) headers['x-special-version'] = version;
        return http.Response(
          body is String ? body : jsonEncode(body),
          status,
          headers: headers,
        );
      });

  test('parse: API adalah sumber kebenaran, field kosong = kosong', () {
    final cfg = SpecialConfig.parse({
      'anniversary': '2026-02-14',
      'pin': '1430',
      'message': 'Selamat hari kasih sayang',
    });
    expect(cfg.anniversary, DateTime(2026, 2, 14));
    expect(cfg.pin, '1430');
    expect(cfg.message, 'Selamat hari kasih sayang');

    final empty = SpecialConfig.parse({});
    expect(empty.anniversary, isNull);
    expect(empty.pin, '');
    expect(empty.message, '');

    final bad = SpecialConfig.parse({
      'anniversary': '2026-02-30',
      'pin': 'abc',
    });
    expect(bad.anniversary, isNull);
    expect(bad.pin, '');
  });

  test('fetch membaca body + versi; error/non-200/base kosong → null', () async {
    Uri? seen;
    final ok = SpecialSync(
      base: 'http://api.test',
      client: MockClient((req) async {
        seen = req.url;
        return http.Response(
          jsonEncode({'anniversary': '2026-02-14', 'pin': '1430'}),
          200,
          headers: {'x-special-version': '7'},
        );
      }),
    );
    addTearDown(ok.close);
    final snap = await ok.fetch();
    expect(seen.toString(), 'http://api.test/v1/special');
    expect(snap, isNotNull);
    expect(snap!.version, 7);
    expect(snap.config.pin, '1430');

    for (final c in [
      client('boom', status: 500),
      client('bukan json'),
    ]) {
      final s = SpecialSync(base: 'http://api.test', client: c);
      addTearDown(s.close);
      final got = await s.fetch();
      expect(got, isNull);
    }

    final unknown = SpecialSync(
      base: 'http://api.test',
      client: client({'unknown': 1}),
    );
    addTearDown(unknown.close);
    final ignored = await unknown.fetch();
    expect(ignored!.config.pin, '');
    expect(ignored.config.anniversary, isNull);

    final off = SpecialSync(base: '', client: client({}));
    addTearDown(off.close);
    expect(await off.fetch(), isNull);
  });

  test('wait memakai long-poll /v1/special/wait?since=', () async {
    Uri? seen;
    final sync = SpecialSync(
      base: 'http://api.test',
      client: MockClient((req) async {
        seen = req.url;
        return http.Response(
          jsonEncode({'message': 'baru'}),
          200,
          headers: {'x-special-version': '9'},
        );
      }),
    );
    addTearDown(sync.close);
    final snap = await sync.wait(since: 4);
    expect(seen.toString(), 'http://api.test/v1/special/wait?since=4');
    expect(snap!.version, 9);
    expect(snap.config.message, 'baru');
  });

  test('sync long-poll menerapkan perubahan API tanpa restart', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    final sp = await SharedPreferences.getInstance();
    final prefs = PreferencesService(sp);
    final firstWait = Completer<http.Response>();
    final secondWait = Completer<http.Response>();
    var waits = 0;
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
        if (req.url.path.endsWith('/wait')) {
          waits++;
          return waits == 1 ? firstWait.future : secondWait.future;
        }
        return http.Response(
          jsonEncode({'pin': '1111', 'message': 'lama'}),
          200,
          headers: {'x-special-version': '1'},
        );
      })),
    ]);
    addTearDown(container.dispose);

    container.read(specialSyncProvider);
    for (var i = 0; i < 50; i++) {
      await Future<void>.delayed(Duration.zero);
      if (container.read(specialPinProvider) == '1111') break;
    }
    expect(container.read(specialPinProvider), '1111');

    firstWait.complete(http.Response(
      jsonEncode({'pin': '2222', 'message': 'baru'}),
      200,
      headers: {'x-special-version': '2'},
    ));
    for (var i = 0; i < 50; i++) {
      await Future<void>.delayed(Duration.zero);
      if (container.read(specialPinProvider) == '2222') break;
    }
    expect(container.read(specialPinProvider), '2222');
    expect(container.read(specialMessageProvider), 'baru');
  });

  test('sync menerapkan config API dan mengosongkan nilai lokal', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({
      'special_anniversary': '2026-01-01',
      'special_pin': '1111',
      'special_unlocked': true,
      'special_message': 'lama',
    });
    final sp = await SharedPreferences.getInstance();
    final prefs = PreferencesService(sp);
    final wait = Completer<http.Response>();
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
        if (req.url.path.endsWith('/wait')) return wait.future;
        return http.Response(
          jsonEncode({
            'anniversary': null,
            'pin': null,
            'message': null,
          }),
          200,
          headers: {'x-special-version': '1'},
        );
      })),
    ]);
    addTearDown(container.dispose);

    container.read(specialSyncProvider);
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(Duration.zero);
      if (container.read(specialPinProvider) == '') break;
    }

    expect(container.read(specialAnniversaryProvider), isNull);
    expect(container.read(specialPinProvider), '');
    expect(container.read(specialMessageProvider), '');
    expect(container.read(specialUnlockedProvider), isFalse);
    expect(prefs.specialAnniversary, '');
    expect(prefs.specialPin, '');
    expect(prefs.specialMessage, '');
    expect(prefs.specialUnlocked, isFalse);
  });
}
