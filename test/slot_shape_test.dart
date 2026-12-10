import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:boothforyou/widgets/canvas/slot_shape.dart';

/// `window.shape` outlines: the original app draws the window band along a
/// shaped path (wavy/scallop), not a plain rounded rect. These assertions
/// pin the path topology so a refactor cannot silently flatten it again.
void main() {
  const rect = Rect.fromLTWH(0, 0, 200, 160);

  test('rect/cloud stay inside their box', () {
    for (final shape in ['rect', 'cloud', null]) {
      final b = slotShapePath(rect: rect, shape: shape, radius: 12, scale: 1)
          .getBounds();
      expect(b.left, closeTo(0, 0.01), reason: '$shape');
      expect(b.top, closeTo(0, 0.01), reason: '$shape');
      expect(b.right, closeTo(200, 0.01), reason: '$shape');
      expect(b.bottom, closeTo(160, 0.01), reason: '$shape');
    }
  });

  test('wavy and scallop bulge outside the box on every edge', () {
    for (final shape in ['wavy', 'scallop']) {
      final b = slotShapePath(rect: rect, shape: shape, radius: 12, scale: 1)
          .getBounds();
      expect(b.top, lessThan(-0.5), reason: '$shape top wave');
      expect(b.bottom, greaterThan(160.5), reason: '$shape bottom wave');
      expect(b.left, lessThan(-0.5), reason: '$shape left wave');
      expect(b.right, greaterThan(200.5), reason: '$shape right wave');
    }
  });

  test('wave amplitude follows the canvas scale', () {
    final small = slotShapePath(
            rect: rect, shape: 'wavy', radius: 12, scale: 0.5)
        .getBounds();
    final large = slotShapePath(
            rect: rect, shape: 'wavy', radius: 12, scale: 1)
        .getBounds();
    expect(-large.top, greaterThan(-small.top));
  });
}
