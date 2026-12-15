import 'package:boothforyou/data/providers/app_providers.dart';
import 'package:boothforyou/data/services/preferences_service.dart';
import 'package:boothforyou/features/settings/special_lock_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<Widget> app({
    required String pin,
    DateTime? anniversary,
    String message = 'Selamat hari kasih sayang',
    required void Function(bool) onResult,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final sp = await SharedPreferences.getInstance();
    final prefs = PreferencesService(sp);
    return ProviderScope(
      overrides: [
        sharedPrefsProvider.overrideWithValue(sp),
        prefsServiceProvider.overrideWithValue(prefs),
        specialPinProvider.overrideWith(() => Seed(pin)),
        specialAnniversaryProvider.overrideWith(() => Seed(anniversary)),
        specialMessageProvider.overrideWith(() => Seed(message)),
      ],
      child: MaterialApp(
        locale: const Locale('id'),
        supportedLocales: const [Locale('id')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () async {
                onResult(await showSpecialLockSheet(context, ref));
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('PIN salah: pesan error, sheet tetap terbuka, tetap terkunci',
      (t) async {
    var result = false;
    await t.pumpWidget(await app(
      pin: '1430',
      onResult: (v) => result = v,
    ));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.enterText(
      find.byKey(const ValueKey('specialKeyField')),
      '0000',
    );
    await t.tap(find.byKey(const ValueKey('specialUnlockButton')));
    await t.pump();

    expect(find.text('Kunci salah, coba lagi'), findsOneWidget);
    expect(find.byKey(const ValueKey('specialKeyField')), findsOneWidget);
    expect(find.text('Selamat hari kasih sayang'), findsNothing);
    expect(result, isFalse);
    final sp = await SharedPreferences.getInstance();
    expect(sp.getBool('special_unlocked'), isNull);
  });

  testWidgets('PIN benar: pesan tampil, tutup mengembalikan true, prefs tersimpan',
      (t) async {
    var result = false;
    await t.pumpWidget(await app(
      pin: '1430',
      onResult: (v) => result = v,
    ));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.enterText(
      find.byKey(const ValueKey('specialKeyField')),
      '1430',
    );
    await t.tap(find.byKey(const ValueKey('specialUnlockButton')));
    await t.pumpAndSettle();

    expect(find.text('Selamat hari kasih sayang'), findsOneWidget);
    await t.tap(find.text('Tutup'));
    await t.pumpAndSettle();
    expect(result, isTrue);
    final sp = await SharedPreferences.getInstance();
    expect(sp.getBool('special_unlocked'), isTrue);
  });

  testWidgets('tanggal jadian DDMM membuka kunci walau PIN kosong', (t) async {
    var result = false;
    await t.pumpWidget(await app(
      pin: '',
      anniversary: DateTime(2026, 2, 14),
      onResult: (v) => result = v,
    ));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.enterText(
      find.byKey(const ValueKey('specialKeyField')),
      '1402',
    );
    await t.tap(find.byKey(const ValueKey('specialUnlockButton')));
    await t.pumpAndSettle();

    expect(find.text('Selamat hari kasih sayang'), findsOneWidget);
    await t.tap(find.text('Tutup'));
    await t.pumpAndSettle();
    expect(result, isTrue);
  });
}
