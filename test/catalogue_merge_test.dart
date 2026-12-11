import 'package:flutter_test/flutter_test.dart';
import 'package:boothforyou/core/catalogue/catalogue_repository.dart';
import 'package:boothforyou/core/catalogue/models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('dedupeSkins', () {
    test('themes body wins, first position kept, no duplicate tiles', () {
      SkinDef oldKawung() => SkinDef.fromJson({
            'id': 'kawung',
            'name': 'Kawung',
            'isPro': true,
            'theme': 'batik',
          });
      SkinDef themeKawung() => SkinDef.fromJson({
            'id': 'kawung',
            'name': 'Batik Kawung',
            'isPro': true,
            'theme': 'batik',
            'bands': {
              'designWidth': 600,
              'designHeight': 1800,
              'header': 10,
              'footer': 10,
            },
          });
      final out = dedupeSkins([
        SkinDef.fromJson({'id': 'plain', 'name': 'Plain', 'isPro': false, 'theme': 'basic'}),
        oldKawung(),
        themeKawung(),
        SkinDef.fromJson({'id': 'boo', 'name': 'Boo', 'isPro': true, 'theme': 'halloween'}),
      ]);
      expect(out.map((s) => s.id), ['plain', 'kawung', 'boo']);
      expect(out[1].name, 'Batik Kawung');
      expect(out[1].raw['bands'], isNotNull);
    });
  });

  /// Tiga skin legacy yang dulu bertabrakan dengan id tema memakai sufiks
  /// `_legacy`: keduanya tampil, dan `skinById` untuk id lama tetap
  /// mengembalikan body tema (arti id tersimpan tidak berubah).
  group('bundled catalogue union', () {
    test('kedua sisi id bertabrakan tetap ada di katalog', () async {
      final cat = await loadCatalogue();
      expect(cat.skins, hasLength(94));
      expect(
        cat.skins
            .where((s) => s.raw['bands'] == null && s.raw['decor'] == null)
            .length,
        16,
        reason: '16 skin legacy skins.json, tidak ada yang dibuang',
      );
      const pairs = {
        'kawung_legacy': 'Kawung',
        'kawung': 'Batik Kawung',
        'mega_mendung_legacy': 'Mega Mendung',
        'cherry_picnic_legacy': 'Cherry Picnic',
        'cherry_picnic': 'Cherry Picnic',
      };
      pairs.forEach((id, name) {
        expect(cat.skinById(id)?.name, name, reason: '$id harus ada');
      });
      expect((cat.skinById('kawung')!.raw['bands'] as Map)['designWidth'], 600);
      expect(cat.skinById('kawung_legacy')!.raw['bands'], isNull);
      expect(cat.skinById('mega_mendung')!.raw['bands'], isNotNull);
      expect(cat.skinById('mega_mendung_legacy')!.raw['bands'], isNull);
      expect(cat.skinById('cherry_picnic')!.raw['bands'], isNotNull);
      expect(cat.skinById('cherry_picnic_legacy')!.raw['bands'], isNull);
    });
  });
}
