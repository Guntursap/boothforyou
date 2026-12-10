import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:boothforyou/core/catalogue/models.dart';
import 'package:boothforyou/widgets/template_canvas.dart';

/// Regression: the full-canvas visual layers (skin background, template
/// layers, stickers) are CustomPaints that hit-test their whole bounds.
/// They must stay transparent to taps or slot selection dies silently.
LayoutTemplate _layout() => LayoutTemplate.fromJson({
      'id': 't',
      'name': 't',
      'category': 'strip',
      'canvas': {'width': 300.0, 'height': 600.0},
      'slots': [
        {'x': 10.0, 'y': 10.0, 'width': 280.0, 'height': 280.0}
      ]
    });

Future<void> _pump(WidgetTester t, void Function(int) onTap) async {
  await t.pumpWidget(MaterialApp(
    home: Scaffold(
       body: TemplateCanvas(
         layout: _layout(),
         skin: SkinDef.fromJson(
             {'id': 's', 'name': 's', 'background': '#333333'}),
         filters: [
           FilterDef.fromJson({'id': 'f', 'name': 'f', 'intensity': 1.0})
         ],
         photos: const [null],
         captionText: '',
         onSlotTap: onTap,
       ),
    ),
  ));
  await t.pump();
}

void main() {
  testWidgets('slot tap reaches onSlotTap past visual layers', (t) async {
    int? tapped;
    await _pump(t, (i) => tapped = i);
    await t.tapAt(const Offset(150, 150));
    await t.pump();
    expect(tapped, 0);
  });
}
