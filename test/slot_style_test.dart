import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:boothforyou/core/catalogue/catalogue_repository.dart';
import 'package:boothforyou/core/catalogue/models.dart';
import 'package:boothforyou/widgets/canvas/slot_geometry.dart';
import 'package:boothforyou/widgets/canvas/slot_style.dart';

/// The baked-in `skins.json` skins ship a `window` frame; the original app
/// draws it around every photo window, so those skins must paint a band in
/// the skin's own window colour. Plain paints none, and a skin that authors
/// `width: 0` keeps no band.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LayoutTemplate layout;
  late Map<String, SkinDef> skins;

  setUpAll(() async {
    final cat = await loadCatalogue();
    layout = cat.templateById('strip_duo_2')!;
    skins = {for (final s in cat.skins) s.id: s};
  });

  SlotStyle styleOf(String skinId) {
    final skin = skins[skinId]!;
    final geometry =
        SlotGeometryResolver(layout: layout, skin: skin).resolve(0, layout.slots[0]);
    return SlotStyle.resolve(
      layout: layout,
      skin: skin,
      geometry: geometry,
      scale: 1.0,
      selected: false,
    );
  }

  test('legacy skins draw the window frame in their own colour', () {
    final canvasShort =
        layout.canvasW < layout.canvasH ? layout.canvasW : layout.canvasH;
    var checked = 0;
    for (final skin in skins.values) {
      if (skin.raw['bands'] != null) continue;
      final win = skin.raw['window'] as Map?;
      if (win == null) continue;
      final width = (win['width'] as num).toDouble();
      final style = styleOf(skin.id);
      expect(style.themed, isFalse, reason: '${skin.id} has no bands');
      expect(style.frameBand, closeTo(width * canvasShort, 0.01),
          reason: '${skin.id} band = window.width * canvas short side');
      if (width > 0) {
        expect(style.frameColor, parseHex(win['color'] as String?),
            reason: '${skin.id} band uses the window colour');
        expect(style.showEmptyBorder, isTrue,
            reason: '${skin.id} empty slots keep the window frame');
        checked++;
      }
    }
    // The catalogue's legacy set is 16 skins: plain ships no `window`, and
    // `confetti_party` and `film` author a zero width. Three skins that
    // collide with themed ids (`cherry_picnic_legacy`, `kawung_legacy`,
    // `mega_mendung_legacy`) carry the `_legacy` suffix, so they reach this
    // branch instead of being shadowed.
    expect(checked, 13);
  });

  test('thumbnail empty slots use the original tile tint', () {
    SlotStyle mini(String skinId) {
      final skin = skins[skinId]!;
      final geometry = SlotGeometryResolver(layout: layout, skin: skin)
          .resolve(0, layout.slots[0]);
      return SlotStyle.resolve(
        layout: layout,
        skin: skin,
        geometry: geometry,
        scale: 1.0,
        selected: false,
        thumbnail: true,
      );
    }

    final ugly = skins['ugly_sweater']!;
    expect(ugly.raw['bands'], isNotNull);
    // Measured #B3202C -> #BF444E in the original panel tiles.
    final tint =
        Color.alphaBlend(const Color(0x29FFFFFF), ugly.background);
    expect(mini('ugly_sweater').fillColor.toARGB32(), tint.toARGB32());
    expect(mini('ugly_sweater').fillColor.toARGB32(), 0xFFBF444E);
    // Plain tiles are grey #DEDEDE, not the canvas #F2F2F2.
    expect(mini('plain').fillColor.toARGB32(), 0xFFDEDEDE);
  });

  test('plain and a zero-width window paint no band', () {
    expect(styleOf('plain').frameBand, 0);
    expect(styleOf('plain').plain, isTrue);
    final film = skins['film']!;
    expect((film.raw['window'] as Map)['width'], 0);
    expect(styleOf('film').frameBand, 0);
  });

  test('themed skins keep their measured band', () {
    // The band is `(window.width + window.rimWidth) * slot short side + 1`
    // design, no gain. A 1.25 gain drew 7.02 on strip_classic_3 where the
    // original measures 5.77 (1280 px capture, merry_christmas).
    double shortSide(String id) {
      final g = SlotGeometryResolver(layout: layout, skin: skins[id]!)
          .resolve(0, layout.slots[0]);
      return math.min(g.w, g.h);
    }

    final thanksgiving = styleOf('happy_thanksgiving');
    expect(thanksgiving.themed, isTrue);
    final win0 = skins['happy_thanksgiving']!.raw['window'] as Map;
    expect((win0['rimWidth'] as num).toDouble(), 0);
    expect(
      thanksgiving.frameBand,
      closeTo((win0['width'] as num).toDouble() * shortSide('happy_thanksgiving') + 1.0,
          0.01),
      reason: 'happy_thanksgiving has no rim: window.width * slot short + 1',
    );

    // 57 of the 77 themed skins author a rim, which is part of the band.
    final halloween = styleOf('trick_or_treat');
    final win1 = skins['trick_or_treat']!.raw['window'] as Map;
    final terms =
        (win1['width'] as num).toDouble() + (win1['rimWidth'] as num).toDouble();
    expect(terms, greaterThan(0));
    expect(
      halloween.frameBand,
      closeTo(terms * shortSide('trick_or_treat') + 1.0, 0.01),
      reason: 'rim skins: (window.width + rimWidth) * slot short + 1',
    );
    expect(halloween.rimWidth,
        closeTo(halloween.frameBand * (win1['rimWidth'] as num) / terms, 0.01),
        reason: 'the rim keeps its share of the band');
  });
}
