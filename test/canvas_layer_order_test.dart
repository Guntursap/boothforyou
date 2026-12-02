import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:boothforyou/core/catalogue/models.dart';
import 'package:boothforyou/widgets/canvas/slot_tile.dart';
import 'package:boothforyou/core/render/sticker_layer.dart';
import 'package:boothforyou/widgets/template_canvas.dart';

/// Skin stickers are card decoration: they must paint under the photo
/// windows, so they never cover a photo or its frame.
void main() {
  testWidgets('stickers paint under the slots', (tester) async {
    final tpl = jsonDecode(File('assets/templates/templates.json').readAsStringSync())
        as Map<String, dynamic>;
    final sk = jsonDecode(File('assets/templates/skins.json').readAsStringSync())
        as Map<String, dynamic>;
    final layout = (tpl['templates'] as List)
        .map((e) => LayoutTemplate.fromJson(e as Map<String, dynamic>))
        .firstWhere((t) => t.id == 'strip_duo_2');
    final halloween = (sk['skins'] as List)
        .map((e) => SkinDef.fromJson(e as Map<String, dynamic>))
        .firstWhere((s) => s.id == 'halloween');
    expect(halloween.raw['stickers'], isNotNull);

    await tester.pumpWidget(MaterialApp(
      home: Center(
        child: TemplateCanvas(
          layout: layout,
          skin: halloween,
          photos: [for (var i = 0; i < layout.slots.length; i++) null],
          hideChrome: false,
          catalogBase: '',
          captionText: '2 DES 2026',
          filters: const [],
          displayWidth: 300,
        ),
      ),
    ));

    final widgets = tester.allWidgets.toList();
    final stickerAt = widgets.indexWhere((w) => w is StickerLayer);
    final slotAt = widgets.indexWhere((w) => w is SlotTile);
    expect(stickerAt, isNonNegative);
    expect(slotAt, isNonNegative);
    // `allWidgets` is depth-first, so a lower index paints first in the Stack.
    expect(stickerAt, lessThan(slotAt));
  });
}
