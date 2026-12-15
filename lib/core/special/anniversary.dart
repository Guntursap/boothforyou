/// Fungsi murni Mode Spesial (tanggal jadian, hari bersama, kunci).
DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String _two(int v) => v.toString().padLeft(2, '0');

/// 'yyyy-MM-dd'.
String formatIsoDay(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${_two(d.month)}-${_two(d.day)}';

/// '' / invalid → null; hasil dayOnly.
DateTime? parseIsoDay(String raw) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(raw);
  if (m == null) return null;
  final y = int.parse(m.group(1)!);
  final mo = int.parse(m.group(2)!);
  final da = int.parse(m.group(3)!);
  final d = DateTime(y, mo, da);
  if (d.year != y || d.month != mo || d.day != da) return null;
  return dayOnly(d);
}

/// Jumlah hari kalender bersama; tanggal di masa depan → 0.
int daysTogether(DateTime anniversary, DateTime now) {
  final diff = dayOnly(now).difference(dayOnly(anniversary)).inDays;
  return diff < 0 ? 0 : diff;
}

/// PIN 4 digit mengisi dan belum dibuka → terkunci.
bool specialLocked({required String pin, required bool unlocked}) =>
    pin.length == 4 && !unlocked;

/// Satu-satunya skin yang tetap boleh dipakai saat terkunci.
const unlockedSkinId = 'plain';

/// Template dasar "Siap pakai" yang tetap boleh dipakai saat terkunci.
const readyTemplateId = 'strip_classic_3';

/// true bila skin terkunci (semua selain plain).
bool isSkinLocked(String id) => id != unlockedSkinId;

/// true bila template terkunci (semua selain template siap pakai).
bool isTemplateLocked(String id) => id != readyTemplateId;

/// Semua id skin yang harus diberi gembok saat Mode Spesial terkunci.
Set<String> lockedSkinIdsFor(Iterable<String> ids) => {
      for (final id in ids)
        if (isSkinLocked(id)) id,
    };

/// Semua id template yang harus diberi gembok saat Mode Spesial terkunci.
Set<String> lockedTemplateIdsFor(Iterable<String> ids) => {
      for (final id in ids)
        if (isTemplateLocked(id)) id,
    };

/// Benar bila [input] sama dengan PIN 4 digit atau 'DDMM' tanggal jadian.
bool matchesSpecialKey({
  required String input,
  required String pin,
  required DateTime? anniversary,
}) {
  if (pin.length == 4 && input == pin) return true;
  if (anniversary != null) {
    final ddmmy = '${_two(anniversary.day)}${_two(anniversary.month)}';
    if (input == ddmmy) return true;
  }
  return false;
}
