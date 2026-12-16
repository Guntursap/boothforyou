import 'dart:io';

import 'package:boothforyou/core/env/app_env.dart';
import 'package:boothforyou/core/theme/app_theme.dart';
import 'package:boothforyou/core/update/update_controller.dart';
import 'package:boothforyou/core/update/update_debug.dart';
import 'package:boothforyou/core/update/update_models.dart';
import 'package:boothforyou/core/update/update_hint_button.dart';
import 'package:boothforyou/core/update/update_page.dart';
import 'package:boothforyou/core/update/update_progress_bar.dart';
import 'package:boothforyou/core/update/update_service.dart';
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

Future<void> _pumpPage(
  WidgetTester t,
  UpdateState state, {
  PreferencesService? prefs,
  String? debugSpec,
  bool auto = false,
  bool settle = true,
}) async {
  await t.pumpWidget(ProviderScope(
    key: UniqueKey(),
    overrides: [
      envProvider.overrideWithValue(_env('owner/repo')),
      appUpdateServiceProvider.overrideWithValue(_fakeService()),
      appUpdateControllerProvider.overrideWith(() => debugSpec == null
          ? _StubController(state)
          : DebugUpdateController(debugSpec)),
      if (prefs != null) prefsServiceProvider.overrideWithValue(prefs),
    ],
    child: _materialApp(Scaffold(
      body: Consumer(
        builder: (context, ref, _) => TextButton(
          onPressed: () => openUpdatePage(context, auto: auto),
          child: const Text('open'),
        ),
      ),
    )),
  ));
  await t.tap(find.text('open'));
  if (settle) {
    await t.pumpAndSettle();
  } else {
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
  }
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

  testWidgets('halaman found: versi, catatan, tiga tombol', (t) async {
    await _pumpPage(
      t,
      UpdateState(
        phase: UpdatePhase.found,
        release: _release,
        currentVersion: '0.0.1',
      ),
    );
    expect(find.text('BoothForYou 0.0.2'), findsOneWidget);
    expect(find.text('0.0.1 → 0.0.2 · 200 B'), findsOneWidget);
    expect(find.text('Perbaikan bug'), findsOneWidget);
    expect(find.text('Perbarui'), findsOneWidget);
    expect(find.text('Nanti'), findsOneWidget);
    expect(find.text('Lewati versi ini'), findsOneWidget);
  });

  testWidgets('skip menyimpan tag dan menutup halaman', (t) async {
    SharedPreferences.setMockInitialValues({});
    final sp = await SharedPreferences.getInstance();
    final prefs = PreferencesService(sp);
    await _pumpPage(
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
    expect(find.text('BoothForYou 0.0.2'), findsNothing);
  });

  testWidgets('state downloading menampilkan persen, byte, dan progress bar',
      (t) async {
    await _pumpPage(
      t,
      UpdateState(
        phase: UpdatePhase.downloading,
        release: _release,
        currentVersion: '0.0.1',
        received: 50,
        total: 200,
      ),
      settle: false,
    );
    expect(find.text('Mengunduh... 25%'), findsOneWidget);
    expect(find.text('50 B / 200 B'), findsOneWidget);
    expect(find.text('Tutup'), findsOneWidget);
    final bar = t.widget<UpdateProgressBar>(find.byType(UpdateProgressBar));
    expect(bar.value, closeTo(0.25, 0.001));
  });

  testWidgets('state failed(network) menampilkan pesan + Coba lagi',
      (t) async {
    await _pumpPage(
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

  testWidgets('state ready menampilkan tombol Pasang + Nanti', (t) async {
    await _pumpPage(
      t,
      UpdateState(
        phase: UpdatePhase.ready,
        release: _release,
        currentVersion: '0.0.1',
      ),
    );
    expect(find.text('BoothForYou 0.0.2'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Pasang'), findsOneWidget);
    expect(find.text('Nanti'), findsOneWidget);
  });

  testWidgets('state upToDate & installed tidak memakai tombol Nanti',
      (t) async {
    await _pumpPage(
      t,
      const UpdateState(
        phase: UpdatePhase.upToDate,
        currentVersion: '0.0.2',
      ),
      auto: true,
    );
    expect(find.text('Sudah versi terbaru'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Cek pembaruan'), findsOneWidget);
    expect(find.text('Nanti'), findsNothing);

    await _pumpPage(
      t,
      UpdateState(phase: UpdatePhase.installed, release: _release),
    );
    expect(find.widgetWithText(FilledButton, 'Tutup'), findsOneWidget);
    expect(find.text('Nanti'), findsNothing);
  });

  testWidgets('state checking menampilkan progress bar', (t) async {
    await t.pumpWidget(ProviderScope(
      overrides: [
        envProvider.overrideWithValue(_env('owner/repo')),
        appUpdateServiceProvider.overrideWithValue(_fakeService()),
        appUpdateControllerProvider.overrideWith(
          () => _StubController(const UpdateState(phase: UpdatePhase.checking)),
        ),
      ],
      child: _materialApp(Scaffold(
        body: Consumer(
          builder: (context, ref, _) => TextButton(
            onPressed: () => openUpdatePage(context, auto: true),
            child: const Text('open'),
          ),
        ),
      )),
    ));
    await t.tap(find.text('open'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 250));
    expect(find.byType(UpdateProgressBar), findsOneWidget);
    expect(find.text('Memeriksa pembaruan...'), findsOneWidget);
  });

  test('UPDATE_DEBUG: checkOnStart hanya untuk fase tawaran', () async {
    final found = ProviderContainer(
      overrides: [
        appUpdateControllerProvider
            .overrideWith(() => DebugUpdateController('found')),
      ],
    );
    addTearDown(found.dispose);
    final release =
        await found.read(appUpdateControllerProvider.notifier).checkOnStart();
    expect(release?.versionName, '0.0.2');

    final up = ProviderContainer(
      overrides: [
        appUpdateControllerProvider
            .overrideWith(() => DebugUpdateController('upToDate')),
      ],
    );
    addTearDown(up.dispose);
    expect(
      await up.read(appUpdateControllerProvider.notifier).checkOnStart(),
      isNull,
    );
  });

  testWidgets('UPDATE_DEBUG=downloading: persen dari state awal', (t) async {
    await _pumpPage(
      t,
      const UpdateState.initial(),
      debugSpec: 'downloading',
      settle: false,
    );
    expect(find.text('Mengunduh... 42%'), findsOneWidget);
  });

  testWidgets('UPDATE_DEBUG=failed:permissionDenied lalu Coba lagi',
      (t) async {
    await _pumpPage(
      t,
      const UpdateState.initial(),
      debugSpec: 'failed:permissionDenied',
    );
    expect(find.text('Izin memasang aplikasi belum diberikan'), findsOneWidget);
    await t.tap(find.text('Coba lagi'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 800));
    expect(find.text('BoothForYou 0.0.2'), findsOneWidget);
    expect(find.text('Perbarui'), findsOneWidget);
  });

  testWidgets('UpdateHintButton: tampilkan ring progres saat mengunduh',
      (t) async {
    await t.pumpWidget(ProviderScope(
      overrides: [
        envProvider.overrideWithValue(_env('owner/repo')),
        appUpdateServiceProvider.overrideWithValue(_fakeService()),
        appUpdateControllerProvider.overrideWith(
          () => _StubController(UpdateState(
            phase: UpdatePhase.downloading,
            release: _release,
            received: 100,
            total: 200,
          )),
        ),
      ],
      child: _materialApp(const Scaffold(body: UpdateHintButton())),
    ));
    await t.pump();
    final ring = t.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );
    expect(ring.value, closeTo(0.5, 0.001));
  });

  testWidgets('UPDATE_DEBUG=found: Perbarui -> unduh -> pasang -> terpasang',
      (t) async {
    await _pumpPage(t, const UpdateState.initial(), debugSpec: 'found');
    await t.tap(find.text('Perbarui'));
    await t.pump();
    expect(find.textContaining('Mengunduh...'), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    await t.pump();
    expect(find.text('Pembaruan terpasang'), findsOneWidget);
  });
}
