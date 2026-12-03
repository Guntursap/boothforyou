import 'package:flutter_test/flutter_test.dart';
import 'package:boothforyou/core/catalogue/catalogue_repository.dart';
import 'package:boothforyou/core/catalogue/models.dart';

void main() {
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
