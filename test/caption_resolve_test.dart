import 'package:boothforyou/core/catalogue/models.dart';
import 'package:flutter_test/flutter_test.dart';

/// The original app prints the date in the app locale without a leading
/// zero: Indonesian `1 DES 2026`, English `1 Dec 2026`.
void main() {
  CaptionDef caption({required bool uppercase}) => CaptionDef(
        x: 0,
        y: 0,
        w: 1,
        h: 1,
        defaultText: '{date}',
        fontSize: 26,
        uppercase: uppercase,
        align: 'center',
        useAccent: false,
      );

  test('id uppercase: 1 DES 2026', () {
    final c = caption(uppercase: true);
    expect(c.resolve(DateTime(2026, 12, 1), locale: 'id'), '1 DES 2026');
  });

  test('en title case: 1 Dec 2026', () {
    final c = caption(uppercase: false);
    expect(c.resolve(DateTime(2026, 12, 1), locale: 'en'), '1 Dec 2026');
  });

  test('uppercase en: 1 DEC 2026', () {
    final c = caption(uppercase: true);
    expect(c.resolve(DateTime(2026, 12, 1), locale: 'en'), '1 DEC 2026');
  });

  test('id title case keeps the layout casing', () {
    final c = caption(uppercase: false);
    expect(c.resolve(DateTime(2026, 12, 1), locale: 'id'), '1 Des 2026');
  });

  test('region and case suffixes normalize', () {
    final c = caption(uppercase: true);
    expect(c.resolve(DateTime(2026, 12, 1), locale: 'id_ID'), '1 DES 2026');
    expect(c.resolve(DateTime(2026, 12, 1), locale: 'ID'), '1 DES 2026');
  });

  test('unknown locale falls back to en', () {
    final c = caption(uppercase: false);
    expect(c.resolve(DateTime(2026, 12, 1), locale: 'xx'), '1 Dec 2026');
  });
}
