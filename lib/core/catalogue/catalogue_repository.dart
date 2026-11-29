import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'models.dart';

/// Bundled catalogue + optional remote overlay.
/// Remote `templates.json`/`events.json` only **add** unknown ids; a reused
/// id is ignored so bundled entries are never replaced or shadowed.
/// Remote skins are not merged (Play 1.2.5 shows bundled skins only).
/// Falls back to bundled assets on any failure.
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
  const Catalogue({
    required this.templates,
    required this.skins,
    required this.filters,
    required this.events,
    required this.aliases,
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

/// Add-if-absent merge: existing ids win; remote only appends unknown ids.
/// Mirrors the original `remote_catalog` contract (reused id is ignored).
@visibleForTesting
List<T> mergeCatalogueById<T>(
  Iterable<T> existing,
  Iterable<T> remote,
  String Function(T) idOf,
) {
  final byId = <String, T>{};
  for (final e in existing) {
    byId[idOf(e)] = e;
  }
  for (final r in remote) {
    final id = idOf(r);
    if (!byId.containsKey(id)) byId[id] = r;
  }
  return byId.values.toList();
}

Catalogue _parseBundled({
  required Map<String, dynamic> templatesJson,
  required Map<String, dynamic> skinsJson,
  required Map<String, dynamic> themesJson,
  required Map<String, dynamic> filtersJson,
  required Map<String, dynamic> eventsJson,
}) {
  final aliases = <String, String>{};
  (templatesJson['aliases'] as Map? ?? {}).forEach((k, v) {
    aliases[k.toString()] = v.toString();
  });
  final templates = ((templatesJson['templates'] as List?) ?? const [])
      .map((e) => LayoutTemplate.fromJson(e as Map<String, dynamic>))
      .toList();
  // Play order: themes.json first, then skins.json-only ids.
  // Shared ids (kawung, mega_mendung, cherry_picnic) keep themes position+body.
  final themeSkins = ((themesJson['skins'] as List?) ?? const [])
      .map((e) => SkinDef.fromJson(e as Map<String, dynamic>))
      .toList();
  final themeIds = {for (final s in themeSkins) s.id};
  final legacySkins = ((skinsJson['skins'] as List?) ?? const [])
      .map((e) => SkinDef.fromJson(e as Map<String, dynamic>))
      .where((s) => !themeIds.contains(s.id))
      .toList();
  final skins = dedupeSkins([...themeSkins, ...legacySkins]);
  final filters = ((filtersJson['filters'] as List?) ?? const [])
      .map((e) => FilterDef.fromJson(e as Map<String, dynamic>))
      .toList();
  final events = ((eventsJson['events'] as List?) ?? const [])
      .map((e) => BoothEvent.fromJson(e as Map<String, dynamic>))
      .toList();
  return Catalogue(
    templates: templates,
    skins: skins,
    filters: filters,
    events: events,
    aliases: aliases,
  );
}

Future<Catalogue> loadCatalogue({String catalogUrl = ''}) async {
  final bundled = _parseBundled(
    templatesJson: await _bundledJson('assets/templates/templates.json'),
    skinsJson: await _bundledJson('assets/templates/skins.json'),
    themesJson: await _bundledJson('assets/templates/skins/themes.json'),
    filtersJson: await _bundledJson('assets/templates/filters.json'),
    eventsJson: await _bundledJson('assets/templates/events.json'),
  );
  if (catalogUrl.isEmpty) return bundled;
  try {
    final base = catalogUrl.endsWith('/') ? catalogUrl : '$catalogUrl/';
    final tRes = await http
        .get(Uri.parse('${base}templates.json'))
        .timeout(const Duration(seconds: 8));
    final eRes = await http
        .get(Uri.parse('${base}events.json'))
        .timeout(const Duration(seconds: 8));
    var templates = List<LayoutTemplate>.from(bundled.templates);
    var events = List<BoothEvent>.from(bundled.events);
    if (tRes.statusCode == 200) {
      final remote = jsonDecode(tRes.body) as Map<String, dynamic>;
      templates = mergeCatalogueById(
        templates,
        [
          for (final e in (remote['templates'] as List? ?? const []))
            LayoutTemplate.fromJson(e as Map<String, dynamic>),
        ],
        (t) => t.id,
      );
    }
    if (eRes.statusCode == 200) {
      final remote = jsonDecode(eRes.body) as Map<String, dynamic>;
      events = mergeCatalogueById(
        events,
        [
          for (final e in (remote['events'] as List? ?? const []))
            BoothEvent.fromJson(e as Map<String, dynamic>),
        ],
        (ev) => ev.id,
      );
    }
    return Catalogue(
      templates: templates,
      skins: bundled.skins,
      filters: bundled.filters,
      events: events,
      aliases: bundled.aliases,
    );
  } catch (_) {
    return bundled;
  }
}

/// Catalogue base for remote `asset` layers (`TemplateLayers`,
/// `TemplateCanvas`): the catalog URL minus its trailing segment.
/// '' = bundled only.
String catalogBaseOf(String catalogUrl) {
  final i = catalogUrl.lastIndexOf('/');
  return i < 0 ? '' : catalogUrl.substring(0, i);
}
