import 'dart:convert';
import 'dart:typed_data';

import 'package:boothforyou/core/catalogue/catalogue_repository.dart';
import 'package:boothforyou/core/catalogue/models.dart';
import 'package:boothforyou/core/filter/lut_filter.dart';
import 'package:boothforyou/core/image/photo_source.dart';
import 'package:boothforyou/core/render/photo_adjust.dart';
import 'package:boothforyou/widgets/template_canvas.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8DwHwAFAAH/'
  'q842iQAAAABJRU5ErkJggg==',
);

void main() {
  test('SlotCrop key round-trips, garbage falls back to default', () {
    const crop = SlotCrop(scale: 2.25, dx: -0.4, dy: 0.75);
    final back = SlotCrop.decode(crop.key);
    expect(back.key, crop.key);
    expect(SlotCrop.decode('nope').key, const SlotCrop().key);
  });

  testWidgets('saved crops reach the slots and gestures report back',
      (tester) async {
    // Asset IO needs the real zone; fake-async would never complete it.
    final cat = (await tester.runAsync(loadCatalogue))!;
    final template = cat.templateById('strip_duo_2')!;
    final captured = <SlotCrop>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: TemplateCanvas(
            layout: template,
            skin: cat.skins.first,
            filters: [
              FilterDef(id: 'none', name: 'None', isPro: false, lut: null)
            ],
            photos: [
              PhotoSource.memory(Uint8List.fromList(_png), 'a'),
              null,
            ],
            captionText: '',
            displayWidth: 200,
            initialCrops: const [SlotCrop(scale: 2)],
            onCropChanged: (_, crop) => captured.add(crop),
          ),
        ),
      ),
    ));
    await tester.pump();

    expect(
      find.byWidgetPredicate((w) => w is FilteredPhoto && w.crop.scale == 2),
      findsOneWidget,
    );

    // Pan inside slot 0: the committed crop comes back through the callback.
    final rect = tester.getRect(find.byType(TemplateCanvas));
    await tester.dragFrom(
        rect.topLeft + const Offset(100, 100), const Offset(-60, 0));
    await tester.pump();
    expect(captured, isNotEmpty);
    expect(captured.last.dx, isNot(0));
    expect(
      find.byWidgetPredicate((w) => w is FilteredPhoto && w.crop.scale == 2),
      findsOneWidget,
    );
  });
}
