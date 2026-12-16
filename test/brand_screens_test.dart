import 'dart:io';
import 'dart:ui' as ui;

import 'package:boothforyou/features/onboarding/splash_screen.dart';
import 'package:boothforyou/features/onboarding/welcome_screen.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalCupertinoLocalizations, GlobalMaterialLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Capture visual splash + welcome ke `$BRAND_OUT/brand-splash.png` dan
/// `brand-welcome.png` (layar HP 390x844).
///
///   BRAND_OUT=screenshots flutter test test/brand_screens_test.dart
///
/// Tanpa BRAND_OUT test ini dilewati, jadi `flutter test` biasa tetap murah.
///
/// Pump dibatasi (tanpa pumpAndSettle/precacheImage): hero bob + carousel
/// drift menjadwalkan frame terus-menerus, dan precacheImage pernah bikin
/// satu test menggantung di VM ini. Gambar aset dibiarkan termuat lewat
/// delay real-time di runAsync.
void main() {
  final out = Platform.environment['BRAND_OUT'];
  if (out == null) {
    test('dilewati: set BRAND_OUT', () {});
    return;
  }

  Future<void> capture(WidgetTester tester, GlobalKey key, String path) async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await tester.runAsync(
      () => boundary.toImage(pixelRatio: 2.0),
    );
    final data = await image!.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(data!.buffer.asUint8List());
  }

  testWidgets('splash', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    final router = GoRouter(
      initialLocation: '/splash',
      routes: [
        GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
        GoRoute(path: '/language', builder: (_, _) => const SizedBox()),
        GoRoute(path: '/welcome', builder: (_, _) => const SizedBox()),
        GoRoute(path: '/home', builder: (_, _) => const SizedBox()),
      ],
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: ProviderScope(
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            routerConfig: router,
            theme: ThemeData.dark(),
          ),
        ),
      ),
    );
    // Logo sudah pop-in, wordmark sudah muncul, navigasi belum jalan.
    await tester.pump(const Duration(milliseconds: 1600));
    // Gambar aset dimuat async; beri waktu real-time supaya logonya
    // ikut ke-capture.
    await tester.runAsync(
      () => Future.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();
    await capture(tester, key, '$out/brand-splash.png');
    // Biarkan timer navigasi 2600 ms jalan sampai habis: test berakhir
    // tanpa timer pending, dan navigasi ke /language ikut teruji.
    await tester.pump(const Duration(milliseconds: 1200));
  });

  testWidgets('welcome', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: ProviderScope(
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData.dark(),
            locale: const Locale('id'),
            supportedLocales: const [Locale('id'), Locale('en')],
            localizationsDelegates: [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const WelcomeScreen(),
          ),
        ),
      ),
    );
    // Intro ring 5200 ms harus selesai supaya kartu sudah mendarat; idle
    // drift jalan terus, jadi pump dibatasi (tanpa pumpAndSettle yang tidak
    // pernah settle).
    await tester.pump(const Duration(seconds: 6));
    // Bake StripThumb → ui.Image butuh event loop nyata.
    await tester.runAsync(
      () => Future.delayed(const Duration(milliseconds: 400)),
    );
    await tester.pump();
    await capture(tester, key, '$out/brand-welcome.png');
  });
}
