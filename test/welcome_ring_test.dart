import 'package:boothforyou/core/catalogue/models.dart';
import 'package:boothforyou/features/onboarding/ring_art.dart';
import 'package:boothforyou/features/onboarding/welcome_ring.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// Ring punya idle drift + intro 5200 ms, jadi **jangan** pakai
/// `pumpAndSettle` di test mana pun yang memuat [WelcomeRing].
LayoutTemplate _t(int i) => LayoutTemplate(
      id: 't$i',
      name: 'T$i',
      category: 'strip',
      isPro: false,
      canvasW: 600,
      canvasH: 1200,
      background: '#FFFFFF',
      accent: '#1A1718',
      slots: const [SlotRect(31.9, 31.9, 536.3, 520.3)],
      themeSlots: null,
      layers: const [],
      caption: null,
      stickerSlots: const [],
      captionSpace: 0,
    );

RingFace _f(int i) => RingFace(
      template: _t(i),
      art: i % 4,
      band: i * 0.1,
      paper: const Color(0xFFBFDDF7),
      accent: const Color(0xFF34507A),
    );

Widget _host(Widget child) => MaterialApp(
      home: Scaffold(body: child),
    );

void main() {
  testWidgets('ring menggambar tanpa exception di 3 fase', (tester) async {
    await tester.pumpWidget(
      _host(
        WelcomeRing(
          faces: [for (var i = 0; i < 14; i++) _f(i)],
          count: 104,
          animateDrift: false,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 900)); // pita masuk
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 1300)); // mengalir
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 3200)); // warna
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('tap ring memicu replay', (tester) async {
    var replays = 0;
    await tester.pumpWidget(
      _host(
        WelcomeRing(
          faces: [for (var i = 0; i < 14; i++) _f(i)],
          count: 104,
          animateDrift: false,
          onReplay: () => replays++,
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 6));
    await tester.tap(find.byType(WelcomeRing));
    await tester.pump(const Duration(milliseconds: 16));
    expect(replays, 1);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('counter memakai jumlah template', (tester) async {
    await tester.pumpWidget(
      _host(
        WelcomeRing(
          faces: [for (var i = 0; i < 3; i++) _f(i)],
          count: 3,
          animateDrift: false,
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 6));
    expect(find.textContaining('3'), findsWidgets);
  });
}
