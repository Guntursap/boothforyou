import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:boothforyou/core/catalogue/models.dart';
import 'package:boothforyou/core/render/sticker/decor_layout.dart';
import 'package:boothforyou/core/render/sticker/sticker_model.dart';

/// `decor.repeat` (and band-wide artwork) must tile across the whole canvas:
/// the original repeats the checker band of `trick_or_treat` and the ribbon
/// of its header, while ordinary cards are drawn once.
void main() {
  late Map<String, LayoutTemplate> layouts;
  late Map<String, SkinDef> skins;

  setUpAll(() {
    final tpl =
        jsonDecode(File('assets/templates/templates.json').readAsStringSync())
            as Map<String, dynamic>;
    final themes = jsonDecode(
            File('assets/templates/skins/themes.json').readAsStringSync())
        as Map<String, dynamic>;
    layouts = {
      for (final e in tpl['templates'] as List)
        (e as Map<String, dynamic>)['id'] as String:
            LayoutTemplate.fromJson(e)
    };
    skins = {
      for (final e in themes['skins'] as List)
        (e as Map<String, dynamic>)['id'] as String: SkinDef.fromJson(e)
    };
  });

  List<DecorPlacement> tiles(String skinId, String itemAssetFragment) {
    final skin = skins[skinId]!;
    final layout = layouts['strip_classic_3']!;
    const scale = 0.5;
    final bands = skin.raw['bands'] as Map?;
    final band = BandScale.fromSkin(skin, layout);
    final item = (skin.raw['decor'] as List)
        .cast<Map>()
        .firstWhere((m) => (m['asset'] as String? ?? '')
            .contains(itemAssetFragment));
    return placeDecorTiles(item,
        band: band, layout: layout, scale: scale, bands: bands);
  }

  test('a repeat item tiles across the canvas width', () {
    const canvasW = 600.0 * 0.5;
    final out = tiles('pass_the_pie', 'edge_1');
    expect(out.length, greaterThan(3));
    // The authored phase may start half a cell before 0; that tile must
    // straddle the left edge so the canvas is fully covered.
    expect(out.first.rect.left, lessThanOrEqualTo(0.01));
    expect(out.first.rect.right, greaterThan(0));
    expect(out.last.rect.right, greaterThanOrEqualTo(canvasW));
    for (var i = 1; i < out.length; i++) {
      expect(out[i].rect.left, closeTo(out[i - 1].rect.right, 0.01));
    }
  });

  test('an ordinary card is drawn once', () {
    expect(tiles('pass_the_pie', 'header_1').length, 1);
    expect(tiles('trick_or_treat', 'footer_1').length, 1);
  });

  test('band-wide header art tiles like the original ribbon', () {
    expect(tiles('trick_or_treat', 'header_1').length, greaterThan(1));
  });
}
