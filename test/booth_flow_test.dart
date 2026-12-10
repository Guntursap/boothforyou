import 'dart:convert';
import 'dart:io';

import 'package:boothforyou/core/render/photo_adjust.dart';
import 'package:boothforyou/features/capture/booth/booth_body.dart';
import 'package:boothforyou/features/capture/booth_review_screen.dart';
import 'package:boothforyou/widgets/canvas/slot_content.dart';
import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// 1x1 transparent PNG, so `Image.file` decodes without touching assets.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8DwHwAFAAH/'
  'q842iQAAAABJRU5ErkJggg==',
);

Widget _host({
  bool running = false,
  int? count,
  int taken = 0,
  bool white = false,
  bool timerMenu = false,
  VoidCallback? onShutter,
  VoidCallback? onTimer,
  void Function(int)? onTimerPick,
}) =>
    MaterialApp(
      home: BoothBody(
        controller: null,
        frames: 3,
        running: running,
        count: count,
        taken: taken,
        white: white,
        timerLabel: '3 dtk',
        timerMenu: timerMenu,
        flash: FlashMode.off,
        onClose: () {},
        onShutter: onShutter ?? () {},
        onFlash: () {},
        onFlip: () {},
        onTimer: onTimer,
        onTimerPick: onTimerPick ?? (_) {},
      ),
    );

void main() {
  testWidgets('countdown shows the number and the shot counter',
      (tester) async {
    await tester.pumpWidget(_host(running: true, count: 2, taken: 1));
    expect(
      find.byWidgetPredicate(
          (w) => w is Text && w.data == '2' && w.style?.fontSize == 120),
      findsOneWidget,
    );
    expect(find.text('Photo 2 of 3'), findsOneWidget);
  });

  testWidgets('idle booth hides countdown and pill', (tester) async {
    await tester.pumpWidget(_host());
    expect(find.textContaining('Photo '), findsNothing);
  });

  testWidgets('front-camera flash paints the screen white', (tester) async {
    await tester.pumpWidget(_host(running: true, white: true));
    expect(
      find.byWidgetPredicate((w) =>
          w is ColoredBox && w.color == Colors.white),
      findsOneWidget,
    );
    // Chrome must stay readable on the white frame.
    expect(
      find.byWidgetPredicate(
          (w) => w is Icon && w.color == Colors.black54 && w.size == 30),
      findsOneWidget,
    );
    await tester.pumpWidget(_host());
    expect(
      find.byWidgetPredicate((w) =>
          w is ColoredBox && w.color == Colors.white),
      findsNothing,
    );
  });

  testWidgets('rail timer label is tappable', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_host(onTimer: () => taps++));
    expect(find.text('3 dtk'), findsOneWidget);
    await tester.tap(find.text('3 dtk'));
    expect(taps, 1);
  });

  testWidgets('timer menu offers off/3/5/10 seconds', (tester) async {
    final picked = <int>[];
    await tester.pumpWidget(_host(timerMenu: true, onTimerPick: picked.add));
    for (final s in boothTimerChoices) {
      await tester.tap(find.text(s == 0 ? 'Off' : '$s s'));
    }
    expect(picked, boothTimerChoices);
  });

  test('clearing a slot drops its committed crop', () {
    final store = SlotGestureStore();
    store.start(0);
    store.update(
      0,
      ScaleUpdateDetails(focalPointDelta: const Offset(30, 10), scale: 1.5),
    );
    store.end(0, 100, 100);
    expect(store.cropOf(0).key, isNot(const SlotCrop().key));
    store.clear(0);
    expect(store.cropOf(0).key, const SlotCrop().key);
    expect(store.liveOf(0), isNull);
  });

  testWidgets('review retakes only the shot being shown', (tester) async {
    // Sync IO: real async futures deadlock inside the fake-async test zone.
    final dir = Directory.systemTemp.createTempSync('review_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final files = [
      for (var i = 0; i < 3; i++) File('${dir.path}/s$i.png'),
    ]..forEach((f) => f.writeAsBytesSync(_png));
    BoothReviewResult? result;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            result = await Navigator.of(context).push<BoothReviewResult>(
              MaterialPageRoute(
                  builder: (_) => BoothReviewScreen(files: files)),
            );
          },
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(PageView), const Offset(-500, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retake'));
    await tester.pumpAndSettle();
    expect(result?.retake, 1);
    expect(result?.use, isNull);
  });
}
