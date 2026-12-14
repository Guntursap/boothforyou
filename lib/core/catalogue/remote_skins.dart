import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'models.dart';

/// Skema path aset skin unduhan di cache lokal: `remote://<id>/<relpath>`.
/// `AppImageLoader` membacanya dari [SkinCache], tidak pernah dari jaringan.
const remoteAssetScheme = 'remote://';

final _idRe = RegExp(r'^[a-z0-9_]{1,40}$');
final _relRe = RegExp(r'^[A-Za-z0-9_./-]+$');
final _shaRe = RegExp(r'^[0-9a-f]{64}$');

/// Satu entri manifest API yang lolos validasi.
class RemoteEntry {
  const RemoteEntry({required this.skin, required this.assets});

  /// Body skin apa adanya (`asset` masih path relatif).
  final Map<String, dynamic> skin;

  /// relpath -> sha256 hex.
  final Map<String, String> assets;

  String get id => skin['id'] as String;
}

/// Entri yang tidak valid dilewati (bukan menggagalkan semuanya).
List<RemoteEntry> parseRemoteEntries(String manifestJson) {
  final out = <RemoteEntry>[];
  try {
    final decoded = jsonDecode(manifestJson);
    if (decoded is! Map) return const [];
    if (decoded['schemaVersion'] != 1) return const [];
    final entries = decoded['skins'];
    if (entries is! List) return const [];
    for (final raw in entries) {
      final entry = _parseEntry(raw);
      if (entry != null) out.add(entry);
    }
  } catch (err) {
    debugPrint('skin remote: manifest tidak terbaca ($err)');
    return const [];
  }
  return out;
}

/// `{"asset": "x.webp"}` -> `{"asset": "remote://<id>/x.webp"}` rekursif.
@visibleForTesting
Map<String, dynamic> rewriteRemoteAssets(Map<String, dynamic> skin, String id) {
  Object? rewrite(Object? value) {
    if (value is Map) {
      return <String, dynamic>{
        for (final e in value.entries)
          e.key.toString(): e.key == 'asset' && e.value is String
              ? '$remoteAssetScheme$id/${e.value}'
              : rewrite(e.value),
      };
    }
    if (value is List) return [for (final v in value) rewrite(v)];
    return value;
  }

  return rewrite(skin) as Map<String, dynamic>;
}

/// Skin siap render: `asset` sudah ditulis ulang ke `remote://`.
List<SkinDef> parseRemoteSkins(String manifestJson) {
  final out = <SkinDef>[];
  for (final entry in parseRemoteEntries(manifestJson)) {
    try {
      out.add(SkinDef.fromJson(rewriteRemoteAssets(entry.skin, entry.id)));
    } catch (err) {
      debugPrint('skin remote: entri ${entry.id} dilewati ($err)');
    }
  }
  return out;
}

RemoteEntry? _parseEntry(Object? raw) {
  if (raw is! Map) return null;
  final skin = raw['skin'];
  final assets = raw['assets'];
  if (skin is! Map || assets is! Map) return null;

  final body = Map<String, dynamic>.from(skin);
  final id = body['id'];
  final name = body['name'];
  final theme = body['theme'];
  if (id is! String || !_idRe.hasMatch(id)) return null;
  if (name is! String || name.trim().isEmpty) return null;
  if (theme is! String || theme.trim().isEmpty) return null;

  final shas = <String, String>{};
  for (final e in assets.entries) {
    final rel = e.key.toString();
    final sha = e.value;
    if (!_relRe.hasMatch(rel) || rel.split('/').contains('..')) return null;
    if (sha is! String || !_shaRe.hasMatch(sha)) return null;
    shas[rel] = sha;
  }
  return RemoteEntry(skin: body, assets: shas);
}
