import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'models.dart';

/// Bundled catalogue + optional remote overlay.
/// Remote `events.json`/`templates.json` replace same-id entries; new ids are
/// added. Falls back to bundled assets on any failure.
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
  final skins = <SkinDef>[
    ...((skinsJson['skins'] as List?) ?? const []).map(
      (e) => SkinDef.fromJson(e as Map<String, dynamic>),
    ),
    ...((themesJson['skins'] as List?) ?? const []).map(
      (e) => SkinDef.fromJson(e as Map<String, dynamic>),
    ),
  ];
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
    final sRes = await http
        .get(Uri.parse('${base}skins.json'))
        .timeout(const Duration(seconds: 8));
    var templates = List<LayoutTemplate>.from(bundled.templates);
    var events = List<BoothEvent>.from(bundled.events);
    var skins = List<SkinDef>.from(bundled.skins);
    if (tRes.statusCode == 200) {
      final remote = jsonDecode(tRes.body) as Map<String, dynamic>;
      final byId = {for (final t in templates) t.id: t};
      for (final e in (remote['templates'] as List? ?? const [])) {
        final t = LayoutTemplate.fromJson(e as Map<String, dynamic>);
        byId[t.id] = t;
      }
      templates = byId.values.toList();
    }
    if (eRes.statusCode == 200) {
      final remote = jsonDecode(eRes.body) as Map<String, dynamic>;
      final byId = {for (final e in events) e.id: e};
      for (final e in (remote['events'] as List? ?? const [])) {
        final ev = BoothEvent.fromJson(e as Map<String, dynamic>);
        byId[ev.id] = ev;
      }
      events = byId.values.toList();
    }
    if (sRes.statusCode == 200) {
      final remote = jsonDecode(sRes.body) as Map<String, dynamic>;
      final byId = {for (final s in skins) s.id: s};
      for (final e in (remote['skins'] as List? ?? const [])) {
        final s = SkinDef.fromJson(e as Map<String, dynamic>);
        byId[s.id] = s;
      }
      skins = byId.values.toList();
    }
    return Catalogue(
      templates: templates,
      skins: skins,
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
