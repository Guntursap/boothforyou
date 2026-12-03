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
    expect(c.skins, hasLength(93));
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
}
