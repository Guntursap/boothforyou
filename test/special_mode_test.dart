import 'package:boothforyou/core/catalogue/catalogue_repository.dart';
import 'package:boothforyou/core/special/anniversary.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('daysTogether hitung hari kalender, bukan jam', () {
    expect(daysTogether(DateTime(2026, 1, 31), DateTime(2026, 3, 1)), 29);
    expect(
      daysTogether(DateTime(2026, 12, 15, 23), DateTime(2026, 12, 15, 1)),
      0,
    );
    expect(daysTogether(DateTime(2026, 12, 15), DateTime(2026, 12, 1)), 0);
  });

  test('parseIsoDay dan formatIsoDay', () {
    expect(parseIsoDay('2026-02-14'), DateTime(2026, 2, 14));
    expect(parseIsoDay(''), isNull);
    expect(parseIsoDay('x'), isNull);
    expect(parseIsoDay('2026-02-30'), isNull);
    expect(formatIsoDay(DateTime(2026, 2, 4)), '2026-02-04');
  });

  test('specialLocked hanya saat PIN 4 digit dan belum dibuka', () {
    expect(specialLocked(pin: '', unlocked: false), isFalse);
    expect(specialLocked(pin: '1430', unlocked: false), isTrue);
    expect(specialLocked(pin: '1430', unlocked: true), isFalse);
  });

  test('matchesSpecialKey terima PIN atau DDMM tanggal jadian', () {
    expect(
      matchesSpecialKey(input: '1430', pin: '1430', anniversary: null),
      isTrue,
    );
    expect(
      matchesSpecialKey(
        input: '1402',
        pin: '9999',
        anniversary: DateTime(2026, 2, 14),
      ),
      isTrue,
    );
    expect(
      matchesSpecialKey(
        input: '1403',
        pin: '9999',
        anniversary: DateTime(2026, 2, 14),
      ),
      isFalse,
    );
  });

  test('aturan kunci: hanya plain dan template siap pakai yang terbuka', () {
    expect(isSkinLocked('plain'), isFalse);
    expect(isSkinLocked('batik_a'), isTrue);
    expect(lockedSkinIdsFor(['plain', 'batik_a']), {'batik_a'});

    expect(isTemplateLocked('strip_classic_3'), isFalse);
    expect(isTemplateLocked('grid_pair_2'), isTrue);
    expect(
      lockedTemplateIdsFor(['strip_classic_3', 'grid_pair_2']),
      {'grid_pair_2'},
    );
  });

  test('special.json bundled memuat id kurasi yang ada di katalog', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final cat = await loadCatalogue();
    expect(cat.specialSkinIds, isNotEmpty);
    for (final id in cat.specialSkinIds) {
      expect(cat.skinById(id), isNotNull, reason: id);
    }
  });
}
