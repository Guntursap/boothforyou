import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'remote_skins.dart';
import 'skin_cache.dart';

/// Sinkron skin unduhan dari API: unduh manifest + aset, verifikasi sha256,
/// tulis ke [SkinCache]. Manifest lama tidak ditimpa bila ada aset gagal.
class SkinSync {
  SkinSync({required this.base, SkinCache? cache, http.Client? client})
      : cache = cache ?? SkinCache.instance,
        _client = client ?? http.Client();

  final String base;
  final SkinCache cache;
  final http.Client _client;

  /// true bila cache berubah (unduhan selesai); false untuk 304/offline/
  /// fitur mati — cache lama dibiarkan apa adanya.
  Future<bool> run() async {
    if (base.isEmpty) return false;
    try {
      final etag = await cache.readEtag();
      final res = await _client.get(
        Uri.parse('$base/v1/skins'),
        headers: etag == null ? null : {'If-None-Match': etag},
      );
      if (res.statusCode == 304) return false;
      if (res.statusCode != 200) return false;
      final body = utf8.decode(res.bodyBytes);
      final entries = parseRemoteEntries(body);
      if (entries.isEmpty) return false;

      for (final entry in entries) {
        for (final asset in entry.assets.entries) {
          final uri = Uri.parse(
              '$base/assets/skins/${entry.id}/${asset.key}');
          final got = await _client.get(uri);
          if (got.statusCode != 200) return false;
          if (sha256.convert(got.bodyBytes).toString() != asset.value) {
            debugPrint('skin sync: sha ${entry.id}/${asset.key} tidak cocok');
            return false;
          }
          await cache.writeAsset(entry.id, asset.key, got.bodyBytes);
        }
      }

      await cache.gc({for (final e in entries) e.id});
      await cache.writeManifest(body);
      final newEtag = res.headers['etag'];
      if (newEtag != null && newEtag.isNotEmpty) {
        await cache.writeEtag(newEtag);
      }
      return true;
    } catch (err) {
      debugPrint('skin sync gagal: $err');
      return false;
    }
  }

  void close() => _client.close();
}
