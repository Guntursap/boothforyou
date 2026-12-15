import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'models.dart';

/// Bundled catalogue + skin unduhan opsional. 104 template, 93 skin,
/// 20 filter, 4 event, read from `assets/templates/`; skin dari API hanya
/// menambah id yang belum ada (lihat [loadCatalogue]).
///
/// [skins] order matches Play: themes.json first, then skins.json-only
/// ids; on id conflict themes body wins (first position kept for
/// themes-first order).
class Catalogue {
  final List<LayoutTemplate> templates;
  final List<SkinDef> skins;
  final List<FilterDef> filters;
  final List<BoothEvent> events;
  final Map<String, String> aliases;

  /// Skin kurasi Mode Spesial; dari `assets/templates/special.json`.
  final Set<String> specialSkinIds;
  const Catalogue({
    required this.templates,
    required this.skins,
    required this.filters,
    required this.events,
    required this.aliases,
    this.specialSkinIds = const {},
  });

  String resolveId(String id) => aliases[id] ?? id;

  LayoutTemplate? templateById(String id) {
    final rid = resolveId(id);
    for (final t in templates) {
      if (t.id == rid) return t;
    }
    return null;
  }

  SkinDef? skinById(String id) {
    for (final s in skins) {
      if (s.id == id) return s;
    }
    return null;
  }

  BoothEvent? activeEvent(DateTime now) {
    for (final e in events) {
      if (e.activeAt(now)) return e;
    }
    return null;
  }

  List<String> get categories =>
      {for (final t in templates) t.category}.toList()..sort();

  /// Theme unik dalam urutan katalog (tanpa 'all'). Dipakai baris chip
  /// kategori Bingkai; tema skin unduhan ikut muncul di sini.
  List<String> get skinThemes {
    final seen = <String>{};
    final out = <String>[];
    for (final s in skins) {
      if (s.theme.isEmpty) continue;
      if (seen.add(s.theme)) out.add(s.theme);
    }
    return out;
  }

  /// Picker row 1: skins dressed for [season] (theme == season id),
  /// in catalogue order. Empty when no season is active.
  List<SkinDef> seasonalSkins(String? season) {
    if (season == null || season.isEmpty) return const [];
    return [
      for (final s in skins)
        if (s.theme == season) s,
    ];
  }

  /// Bingkai carousel order (mirrors the original): plain pinned first,
  /// then the active season's skins, then everything else in catalogue
  /// order. Without an active season this is plain catalogue order.
  List<SkinDef> bingkaiSkins(String? season) {
    final seasonal = seasonalSkins(season);
    final seasonalIds = {for (final s in seasonal) s.id};
    final ordered = <SkinDef>[];
    for (final s in skins) {
      if (s.id == 'plain') {
        ordered.insert(0, s);
        break;
      }
    }
    ordered.addAll(seasonal);
    for (final s in skins) {
      if (s.id != 'plain' && !seasonalIds.contains(s.id)) {
        ordered.add(s);
      }
    }
    return ordered;
  }
}

Future<Map<String, dynamic>> _bundledJson(String path) async {
  final s = await rootBundle.loadString(path);
  return jsonDecode(s) as Map<String, dynamic>;
}

/// File katalog opsional: hilang/rusak → map kosong.
Future<Map<String, dynamic>> _optionalJson(String path) async {
  try {
    return await _bundledJson(path);
  } catch (_) {
    return const {};
  }
}

/// One entry per skin id. [ordered] is the desired carousel order
/// (Play: themes.json first, then skins.json-only); on id conflict the
/// later body wins while the first position is kept.
@visibleForTesting
List<SkinDef> dedupeSkins(List<SkinDef> ordered) {
  final byId = <String, SkinDef>{};
  for (final s in ordered) {
    byId[s.id] = s;
  }
  return byId.values.toList();
}

/// Skin unduhan: ditandai remote, dan theme yang tidak dikenal bundled
/// (mis. placeholder API `remote`) masuk ke `basic` supaya picker tidak
/// menampilkan kategori palsu.
SkinDef _downloaded(SkinDef s, Set<String> bundledThemes) => SkinDef(
      id: s.id,
      name: s.name,
      theme: bundledThemes.contains(s.theme) ? s.theme : 'basic',
      isPro: s.isPro,
      isNew: s.isNew,
      isRemote: true,
      raw: s.raw,
    );

Catalogue _parseBundled({
  required Map<String, dynamic> templatesJson,
  required Map<String, dynamic> skinsJson,
  required Map<String, dynamic> themesJson,
  required Map<String, dynamic> filtersJson,
  required Map<String, dynamic> eventsJson,
  Map<String, dynamic> specialJson = const {},
  List<SkinDef> extraSkins = const [],
}) {
  final aliases = <String, String>{};
  (templatesJson['aliases'] as Map? ?? {}).forEach((k, v) {
    aliases[k.toString()] = v.toString();
  });
  final templates = ((templatesJson['templates'] as List?) ?? const [])
      .map((e) => LayoutTemplate.fromJson(e as Map<String, dynamic>))
      .toList();
  // Play order: themes.json first, then skins.json-only ids.
  // Shared ids: legacy yang bertabrakan dengan tema memakai sufiks
  // `_legacy` (kawung_legacy, ...), jadi filter di bawah tidak membuang
  // body legacy apa pun. Id baru yang bertabrakan wajib disufiks juga.
  final themeSkins = ((themesJson['skins'] as List?) ?? const [])
      .map((e) => SkinDef.fromJson(e as Map<String, dynamic>))
      .toList();
  final themeIds = {for (final s in themeSkins) s.id};
  final legacySkins = ((skinsJson['skins'] as List?) ?? const [])
      .map((e) => SkinDef.fromJson(e as Map<String, dynamic>))
      .where((s) => !themeIds.contains(s.id))
      .toList();
  final skins = dedupeSkins([...themeSkins, ...legacySkins]);
  // Skin unduhan bersifat aditif: id yang sudah ada di bundled menang,
  // jadi API tidak bisa menimpa skin bawaan.
  final bundledIds = {for (final s in skins) s.id};
  final bundledThemes = {for (final s in skins) s.theme};
  final mergedSkins = dedupeSkins([
    ...skins,
    for (final s in extraSkins)
      if (!bundledIds.contains(s.id)) _downloaded(s, bundledThemes),
  ]);
  final filters = ((filtersJson['filters'] as List?) ?? const [])
      .map((e) => FilterDef.fromJson(e as Map<String, dynamic>))
      .toList();
  final events = ((eventsJson['events'] as List?) ?? const [])
      .map((e) => BoothEvent.fromJson(e as Map<String, dynamic>))
      .toList();
  final specialIds = {
    for (final id in (specialJson['skins'] as List? ?? const []))
      id.toString()
  };
  return Catalogue(
    templates: templates,
    skins: mergedSkins,
    filters: filters,
    events: events,
    aliases: aliases,
    specialSkinIds: specialIds,
  );
}

Future<Catalogue> loadCatalogue({List<SkinDef> extraSkins = const []}) async =>
    _parseBundled(
      templatesJson: await _bundledJson('assets/templates/templates.json'),
      skinsJson: await _bundledJson('assets/templates/skins.json'),
      themesJson: await _bundledJson('assets/templates/skins/themes.json'),
      filtersJson: await _bundledJson('assets/templates/filters.json'),
      eventsJson: await _bundledJson('assets/templates/events.json'),
      specialJson: await _optionalJson('assets/templates/special.json'),
      extraSkins: extraSkins,
    );

/// Saring carousel ke satu theme; `'all'` = tanpa saring, dan
/// [downloadedSkinFilterId] = hanya skin unduhan (bukan kategori theme).
List<SkinDef> filterSkinsByTheme(List<SkinDef> skins, String theme) =>
    switch (theme) {
      'all' => skins,
      downloadedSkinFilterId => [
          for (final s in skins)
            if (s.isRemote) s,
        ],
      _ => [
          for (final s in skins)
            if (s.theme == theme) s,
        ],
    };

/// Id filter khusus daftar skin unduhan; tidak pernah muncul sebagai kategori
/// theme dan tidak bentrok dengan id theme bundled.
const downloadedSkinFilterId = 'downloaded';
