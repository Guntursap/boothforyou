import 'package:flutter_test/flutter_test.dart';
import 'package:boothforyou/core/catalogue/catalogue_repository.dart';
import 'package:boothforyou/core/catalogue/models.dart';

void main() {
  group('mergeCatalogueById (remote add-if-absent)', () {
    SkinDef skin(String id, {String name = '', bool bands = false}) {
      final j = <String, dynamic>{
        'id': id,
        'name': name.isEmpty ? id : name,
        'isPro': false,
        'theme': 'basic',
      };
      if (bands) {
        j['bands'] = {
          'designWidth': 600,
          'designHeight': 1800,
          'header': 100,
          'footer': 100,
        };
      }
      return SkinDef.fromJson(j);
    }

    test('reused id is ignored — bundled body wins', () {
      final bundled = [skin('trick_or_treat', name: 'Theme', bands: true)];
      final remote = [skin('trick_or_treat', name: 'Remote', bands: false)];
      final out = mergeCatalogueById(bundled, remote, (s) => s.id);
      expect(out, hasLength(1));
      expect(out.first.name, 'Theme');
      expect(out.first.raw['bands'], isNotNull);
    });

    test('unknown remote ids are appended after bundled', () {
      final bundled = [skin('plain', name: 'Plain')];
      final remote = [
        skin('pumpkin_patch', name: 'Pumpkin'),
        skin('haunted', name: 'Haunted'),
      ];
      final out = mergeCatalogueById(bundled, remote, (s) => s.id);
      expect(out.map((s) => s.id), ['plain', 'pumpkin_patch', 'haunted']);
    });

    test('template layer path of bundled is not replaced by remote', () {
      LayoutTemplate t(String id, String asset) => LayoutTemplate.fromJson({
            'id': id,
            'canvas': {'width': 600, 'height': 1800},
            'slots': [
              {'x': 0, 'y': 0, 'width': 10, 'height': 10},
            ],
            'layers': [
              {'type': 'asset', 'asset': asset, 'x': 0, 'y': 0, 'width': 1, 'height': 1, 'z': 1},
            ],
          });
      final bundled = [
        t('dear_diary', 'assets/templates/strips/dear_diary.webp'),
      ];
      final remote = [t('dear_diary', 'strips/dear_diary.webp')];
      final out = mergeCatalogueById(bundled, remote, (x) => x.id);
      expect(out.single.layers.single['asset'],
          'assets/templates/strips/dear_diary.webp');
    });
  });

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
}
