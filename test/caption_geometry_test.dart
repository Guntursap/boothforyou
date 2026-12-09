import 'package:boothforyou/core/catalogue/catalogue_repository.dart';
import 'package:boothforyou/core/catalogue/models.dart';
import 'package:boothforyou/widgets/canvas/caption_geometry.dart';
import 'package:flutter_test/flutter_test.dart';

/// Kunci perilaku pill: skin tema menentukan posisi captio (ref app asli
/// menaruh pill di 83,0..90,1% tinggi kanvas untuk 24 layout × skin tema),
/// `layout.caption` hanya fallback untuk skin tanpa blok `caption`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Catalogue catalogue;

  setUpAll(() async {
    catalogue = await loadCatalogue();
  });

  CaptionDef resolve(String layoutId, String skinId) => resolveCaption(
        catalogue.templateById(layoutId)!,
        catalogue.skinById(skinId)!,
      )!;

  ({double x, double y}) center(CaptionDef c) =>
      (x: c.x + c.w / 2, y: c.y + c.h / 2);

  test('strip_header_3/4 tanpa captionSpace: pill ikut skin (bawah)', () {
    final c3 = resolve('strip_header_3', 'trick_or_treat');
    expect(c3.w, 230);
    expect(c3.fontSize, 24);
    // captionSpace 0 -> posisi footer skin: 1800 - 178 = 1622.
    expect(center(c3).x, closeTo(300, 1));
    expect(center(c3).y, closeTo(1622, 1));

    final c4 = resolve('strip_header_4', 'trick_or_treat');
    expect(center(c4).x, closeTo(300, 1));
    expect(center(c4).y, closeTo(1622, 1));
  });

  test('grid_frame_8 (slot caption di tengah) pill di lubang tengah', () {
    final c = resolve('grid_frame_8', 'trick_or_treat');
    // Pusat lubang grid tema: bbox themeSlots 93..984,1 x 192..828,1 ->
    // (538,6 / 510,1). Ukuran tetap dari skin (art 0,9).
    expect(c.w, closeTo(207, 0.1));
    expect(c.fontSize, closeTo(21.6, 0.01));
    expect(center(c).x, closeTo(538.6, 1));
    expect(center(c).y, closeTo(510.1, 1));
  });

  test('landscape_strip_3 menskalakan pill dengan art 0,5', () {
    final c = resolve('landscape_strip_3', 'trick_or_treat');
    expect(c.w, closeTo(115, 0.01));
    expect(c.fontSize, closeTo(12, 0.01));
    // bottomGap 178x0,5 = 89 -> pusat 600-89 = 511 (ref 517,8).
    expect(center(c).y, closeTo(511, 1));
    expect(center(c).x, closeTo(900, 1));
  });

  test('strip_classic_3 sama dengan skin pill, bukan layout caption', () {
    final c = resolve('strip_classic_3', 'trick_or_treat');
    expect(c.w, 230);
    expect(c.fontSize, 24);
    expect(center(c).y, closeTo(1622, 1));
    // layout.caption strip_classic_3 ada di 96% (1728) - bukan posisi pill.
    expect(center(c).y, lessThan(1700));
  });

  test('skin tanpa blok caption memakai layout caption apa adanya', () {
    final c = resolve('strip_header_3', 'halloween');
    final layout = catalogue.templateById('strip_header_3')!.caption!;
    expect(c.x, layout.x);
    expect(c.y, layout.y);
    expect(c.w, layout.w);
    expect(c.h, layout.h);
  });

  test('layout tanpa caption tidak punya pill', () {
    expect(catalogue.templateById('collage_scatter_4')!.caption, isNull);
    expect(
      resolveCaption(catalogue.templateById('collage_scatter_4')!,
          catalogue.skinById('trick_or_treat')!),
      isNull,
    );
  });
}
