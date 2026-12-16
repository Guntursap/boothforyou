import 'dart:io';

import 'package:boothforyou/core/env/app_env.dart';
import 'package:boothforyou/core/theme/app_theme.dart';
import 'package:boothforyou/core/update/update_controller.dart';
import 'package:boothforyou/core/update/update_models.dart';
import 'package:boothforyou/core/update/update_service.dart';
import 'package:boothforyou/core/update/update_sheet.dart';
import 'package:boothforyou/data/providers/app_providers.dart';
import 'package:boothforyou/data/services/preferences_service.dart';
import 'package:boothforyou/features/settings/settings_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Controller stub: state tetap sesuai skenario, aksi tidak menyentuh IO
/// kecuali `skip()` yang memang menguji prefs.
class _StubController extends UpdateController {
  _StubController(this._initial);

  final UpdateState _initial;

  @override
  UpdateState build() => _initial;
}

final _release = AppRelease(
  tag: 'v0.0.2+2',
  versionName: '0.0.2',
  buildNumber: 2,
  notes: 'Perbaikan bug',
  apkUrl: Uri.parse('https://github.com/o/r/releases/download/x/app.apk'),
  apkSize: 200,
  sha256: 'f' * 64,
);

UpdateService _fakeService() => UpdateService(
      repo: 'owner/repo',
      client: MockClient((_) async => http.Response('', 500)),
      cacheDir: () async => Directory.systemTemp,
      packageInfo: () async => PackageInfo(
        appName: 'BoothForYou',
        packageName: 'com.boothforyou.app',
        version: '0.0.1',
        buildNumber: '1',
      ),
      channel: const MethodChannel('boothforyou/app_update'),
    );

AppEnv _env(String repo) => AppEnv(
      sentryDsn: '',
      sentryTracesRate: 0,
      debugOverlay: false,
      appUpdateRepo: repo,
    );

Widget _materialApp(Widget home) => MaterialApp(
      theme: buildAppTheme(Brightness.light),
      locale: const Locale('id'),
      supportedLocales: const [Locale('id')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: home,
    );

Future<void> _pumpSheet(
  WidgetTester t,
  UpdateState state, {
  PreferencesService? prefs,
}) async {
  await t.pumpWidget(ProviderScope(
    overrides: [
      envProvider.overrideWithValue(_env('owner/repo')),
      appUpdateServiceProvider.overrideWithValue(_fakeService()),
      appUpdateControllerProvider.overrideWith(() => _StubController(state)),
      if (prefs != null) prefsServiceProvider.overrideWithValue(prefs),
    ],
    child: _materialApp(Scaffold(
      body: Consumer(
        builder: (context, ref, _) => TextButton(
          onPressed: () => showUpdateSheet(context, auto: false),
          child: const Text('open'),
        ),
      ),
    )),
  ));
  await t.tap(find.text('open'));
  await t.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Di flutter_test, defaultTargetPlatform selalu TargetPlatform.android.
  Future<PreferencesService> prefsWith(Map<String, Object> seed) async {
    SharedPreferences.setMockInitialValues(seed);
    return PreferencesService(await SharedPreferences.getInstance());
  }

  testWidgets('Settings: baris update muncul saat repo valid, hilang saat kosong',
      (t) async {
    Future<void> pump(String repo) async {
      final prefs = await prefsWith({});
      await t.pumpWidget(ProviderScope(
        overrides: [
          envProvider.overrideWithValue(_env(repo)),
          prefsServiceProvider.overrideWithValue(prefs),
          appUpdateServiceProvider.overrideWithValue(_fakeService()),
        ],
        child: _materialApp(const SettingsScreen()),
      ));
      await t.pump();
    }

    await pump('owner/repo');
    expect(find.text('Perbarui aplikasi'), findsOneWidget);

    await pump('');
    expect(find.text('Perbarui aplikasi'), findsNothing);
  });

  testWidgets('sheet found: judul, versi, catatan, tiga tombol', (t) async {
    await _pumpSheet(
      t,
      UpdateState(
        phase: UpdatePhase.found,
        release: _release,
        currentVersion: '0.0.1',
      ),
    );
    expect(find.text('Pembaruan tersedia'), findsOneWidget);
    expect(find.text('0.0.1 -> 0.0.2'), findsOneWidget);
    expect(find.text('Perbaikan bug'), findsOneWidget);
    expect(find.text('Perbarui'), findsOneWidget);
    expect(find.text('Nanti'), findsOneWidget);
    expect(find.text('Lewati versi ini'), findsOneWidget);
  });

  testWidgets('skip menyimpan tag dan menutup sheet', (t) async {
    SharedPreferences.setMockInitialValues({});
    final sp = await SharedPreferences.getInstance();
    final prefs = PreferencesService(sp);
    await _pumpSheet(
      t,
      UpdateState(
        phase: UpdatePhase.found,
        release: _release,
        currentVersion: '0.0.1',
      ),
      prefs: prefs,
    );
    await t.tap(find.text('Lewati versi ini'));
    await t.pumpAndSettle();
    expect(prefs.updateSkippedTag, 'v0.0.2+2');
    expect(find.text('Pembaruan tersedia'), findsNothing);
  });

  testWidgets('state downloading menampilkan persen', (t) async {
    await _pumpSheet(
      t,
      UpdateState(
        phase: UpdatePhase.downloading,
        release: _release,
        currentVersion: '0.0.1',
        received: 50,
        total: 200,
      ),
    );
    expect(find.text('Mengunduh... 25%'), findsOneWidget);
  });

  testWidgets('state failed(network) menampilkan pesan + Coba lagi',
      (t) async {
    await _pumpSheet(
      t,
      UpdateState(
        phase: UpdatePhase.failed,
        release: _release,
        currentVersion: '0.0.1',
        error: UpdateError.network,
      ),
    );
    expect(find.text('Gagal mengunduh. Periksa koneksimu.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('state ready menampilkan tombol Pasang', (t) async {
    await _pumpSheet(
      t,
      UpdateState(
        phase: UpdatePhase.ready,
        release: _release,
        currentVersion: '0.0.1',
      ),
    );
    expect(find.widgetWithText(FilledButton, 'Pasang'), findsOneWidget);
  });
}
