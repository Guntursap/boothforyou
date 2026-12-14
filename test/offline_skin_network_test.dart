import 'package:flutter_test/flutter_test.dart';
import 'package:boothforyou/core/catalogue/catalogue_repository.dart';
import 'package:boothforyou/core/image/image_loader.dart';

/// Skin hanya dari aset bundled: katalog dibaca dari `assets/` dan tidak
/// ada loader gambar yang menembak jaringan.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('katalog hanya bundel', () async {
    final c = await loadCatalogue();
    expect(c.templates, hasLength(104));
    // 77 di themes.json + 16 di skins.json (3 id dilepas dari tabrakan
    // lewat sufiks _legacy).
    expect(c.skins, hasLength(94));
    expect(c.filters, hasLength(20));
    expect(c.events, hasLength(4));
    final cloud = c.skins.firstWhere((s) => s.id == 'happy_halloween');
    expect((cloud.raw['window'] as Map)['shape'], 'cloud');
    for (final id in ['happy_halloween', 'ghost_squad', 'party_time']) {
      final s = c.skinById(id);
      expect(s, isNotNull, reason: '$id harus tetap ada');
      expect((s!.raw['window'] as Map)['shape'], 'cloud');
    }
  });

  test('loader gambar hanya membaca aset bundel', () async {
    const l = BundledImageLoader();
    expect(
      await l.load('assets/templates/skins/themes/ghost_squad/header_1.webp'),
      isNotNull,
    );
    // Path relatif adalah bentuk remote lama; tidak ada fallback jaringan.
    expect(await l.load('strips/aurora_strip.png'), isNull);
  });

  test('loader produksi tidak menyentuh jaringan', () async {
    // Path non-`remote://` tetap bundled: tidak dikenal -> null, bukan HTTP.
    expect(await const AppImageLoader().load('strips/x.png'), isNull);
    // Skin unduhan yang tidak ada di cache -> null (tanpa fallback jaringan).
    expect(await const AppImageLoader().load('remote://tidak/ada.webp'), isNull);
  });

  /// Tiga skin legacy yang dulu tertimpa id tema tetap ada di daftar
  /// carousel Bingkai, berdampingan dengan skin tema bernama sama.
  ///
  /// Bukti widget-nya berupa render statis (`MATRIX_MODE=places`:
  /// `home`/`picker`/`editor`/`panel` untuk keenam id). Tes widget yang
  /// mem-pump `SkinCarousel` tidak dipakai: setiap tile menggambar
  /// `TemplateCanvas` 600x1800 penuh, dan 6 tile saja tidak selesai dalam
  /// batas waktu tes.
  test('carousel Bingkai memuat kedua sisi id bertabrakan', () async {
    final c = await loadCatalogue();
    const wanted = [
      'kawung_legacy',
      'kawung',
      'mega_mendung_legacy',
      'mega_mendung',
      'cherry_picnic_legacy',
      'cherry_picnic',
    ];
    final ids = [for (final s in c.bingkaiSkins(null)) s.id];
    expect(ids, containsAll(wanted));
    expect(ids.toSet(), hasLength(ids.length), reason: 'tidak ada id ganda');
    expect(c.skinById('kawung')!.name, 'Batik Kawung');
    expect(c.skinById('kawung_legacy')!.name, 'Kawung');
  });
}
