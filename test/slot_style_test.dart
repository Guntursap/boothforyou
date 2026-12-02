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
    for (final id in ['soft_dots', 'notebook', 'seoul_pastel', 'candy_stripe']) {
      final skin = skins[id]!;
      final win = skin.raw['window'] as Map?;
      expect(win, isNotNull, reason: '$id ships a window');
      final width = (win!['width'] as num).toDouble();
      final short = layout.canvasW < layout.canvasH ? layout.canvasW : layout.canvasH;
      final style = styleOf(id);
      expect(style.themed, isFalse, reason: '$id has no bands');
      expect(style.frameBand, closeTo(width * short, 0.01),
          reason: '$id band = window.width * canvas short side');
      expect(style.frameColor, parseHex(win['color'] as String?),
          reason: '$id band uses the window colour');
      expect(style.showEmptyBorder, isTrue,
          reason: '$id empty slots keep the window frame');
    }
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
