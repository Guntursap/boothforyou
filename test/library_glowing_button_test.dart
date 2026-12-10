import 'package:boothforyou/widgets/ui/library_glowing_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) => MaterialApp(
      theme: ThemeData(
        colorScheme: const ColorScheme.dark(primary: Color(0xFFF0A35E)),
      ),
      home: Scaffold(
        body: Center(child: SizedBox(width: 260, child: child)),
      ),
    );

/// Dekorasi yang benar-benar dicat `AnimatedContainer` setelah animasi selesai.
BoxDecoration _painted(WidgetTester t) => t
    .widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(AnimatedContainer),
            matching: find.byType(DecoratedBox),
          )
          .first,
    )
    .decoration as BoxDecoration;

double _paintedScale(WidgetTester t) => t
    .widget<ScaleTransition>(
      find
          .descendant(
            of: find.byType(AnimatedScale),
            matching: find.byType(ScaleTransition),
          )
          .first,
    )
    .scale
    .value;

Future<void> _settle(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(milliseconds: 250));
}

void main() {
  testWidgets('label tampil dan tap diteruskan', (t) async {
    var taps = 0;
    await t.pumpWidget(
      _wrap(LibraryGlowingButton(label: 'Proyek baru', onPressed: () => taps++)),
    );
    expect(find.text('Proyek baru'), findsOneWidget);
    await t.tap(find.text('Proyek baru'));
    expect(taps, 1);
  });

  testWidgets('onPressed null: tap mati, tanpa glow', (t) async {
    await t.pumpWidget(
      _wrap(LibraryGlowingButton(label: 'Proyek baru', onPressed: null)),
    );
    final g = await t.startGesture(t.getCenter(find.text('Proyek baru')));
    await _settle(t);
    expect(_painted(t).boxShadow, isEmpty);
    expect(_paintedScale(t), 1);
    await g.up();
  });

  testWidgets('tekan menyalakan glow + skala, lepas memadamkan', (t) async {
    await t.pumpWidget(
      _wrap(LibraryGlowingButton(label: 'Go', onPressed: () {})),
    );
    expect(_painted(t).boxShadow, isEmpty);
    expect(_paintedScale(t), 1);
    final g = await t.startGesture(t.getCenter(find.text('Go')));
    await _settle(t);
    expect(_painted(t).boxShadow, isNotEmpty);
    expect(_paintedScale(t), closeTo(1.03, 0.001));
    await g.up();
    await _settle(t);
    expect(_painted(t).boxShadow, isEmpty);
    expect(_paintedScale(t), 1);
  });

  testWidgets('style dan borderRadius diteruskan', (t) async {
    await t.pumpWidget(
      _wrap(LibraryGlowingButton(
        label: 'Go',
        onPressed: () {},
        borderRadius: BorderRadius.circular(28),
        style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
      )),
    );
    // Tema 60 px kalah dari `style` pemanggil; tap target M3 ikut menaikkan.
    expect(t.getSize(find.byType(FilledButton)).height, lessThan(60));
    expect(_painted(t).borderRadius, BorderRadius.circular(28));
  });
}
