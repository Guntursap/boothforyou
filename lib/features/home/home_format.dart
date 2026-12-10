import 'package:material_ui/material_ui.dart';

import '../../core/catalogue/catalogue_repository.dart';
import '../../core/catalogue/models.dart';
import '../../data/models/project.dart';
import '../../l10n/strings.dart';

/// Template berdasarkan id proyek, atau null bila katalog tidak punya.
LayoutTemplate? templateOf(Catalogue catalogue, String id) {
  for (final t in catalogue.templates) {
    if (t.id == id) return t;
  }
  return null;
}

/// Skin berdasarkan id proyek; jatuh ke skin pertama katalog.
SkinDef skinOf(Catalogue catalogue, String id) {
  for (final s in catalogue.skins) {
    if (s.id == id) return s;
  }
  return catalogue.skins.first;
}

/// Filter berdasarkan id; id tak dikenal jatuh ke filter pertama katalog
/// (aturan yang sama dengan `EditorController.slotFilter`).
FilterDef filterOf(Catalogue catalogue, String id) {
  for (final f in catalogue.filters) {
    if (f.id == id) return f;
  }
  return catalogue.filters.first;
}

/// Teks caption kanvas: null = tanggal template, '' = dimatikan,
/// lainnya teks tersimpan (aturan `EditorController.captionText`).
String captionOf(Project p, LayoutTemplate t,
    {required DateTime now, required String locale}) {
  final c = p.look.caption;
  if (c == '') return '';
  if (c == null) return t.caption?.resolve(now, locale: locale) ?? '';
  return c;
}

/// Label "diedit" ringkas: hari ini / kemarin / dd/MM/yyyy.
String editedLabel(BuildContext context, DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  if (diff <= 0) return tr(context, 'editedToday');
  if (diff == 1) return tr(context, 'editedYesterday');
  final dd = d.day.toString().padLeft(2, '0');
  final mm = d.month.toString().padLeft(2, '0');
  return '$dd/$mm/${d.year}';
}
