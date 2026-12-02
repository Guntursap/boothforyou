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
    // The catalogue's legacy set is 13 skins: plain ships no `window`, and
    // `confetti_party` and `film` author a zero width. Three ids that exist
    // in `skins.json` (`cherry_picnic`, `kawung`, `mega_mendung`) are
    // shadowed by themed versions, so they never reach this branch.
    expect(checked, 10);
  });

  test('plain and a zero-width window paint no band', () {
    expect(styleOf('plain').frameBand, 0);
    expect(styleOf('plain').plain, isTrue);
    final film = skins['film']!;
    expect((film.raw['window'] as Map)['width'], 0);
    expect(styleOf('film').frameBand, 0);
  });

  test('themed skins keep their measured band', () {
    final style = styleOf('happy_thanksgiving');
    expect(style.themed, isTrue);
    expect(style.frameBand, greaterThan(0));
  });
}
