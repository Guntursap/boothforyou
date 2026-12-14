import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'models.dart';
import 'remote_skins.dart';

/// Cache disk skin unduhan, satu instance proses (pola sama dengan
/// `PhotoImageCache.shared`).
///
/// Root default `<appSupport>/skins` — sengaja bukan cache dir OS supaya
/// skin bertahan saat cache dibersihkan. Semua IO menelan error dan
/// mengembalikan null/[]/0: widget tidak pernah menerima exception dari sini.
class SkinCache {
  SkinCache({Future<Directory> Function()? root})
      : _root = root ?? _defaultRoot;

  static final SkinCache instance = SkinCache();

  final Future<Directory> Function() _root;

  static Future<Directory> _defaultRoot() async =>
      Directory('${(await getApplicationSupportDirectory()).path}/skins');

  static const _manifestFile = 'manifest.json';
  static const _etagFile = 'etag.txt';

  /// Direktori skin [id], dibuat bila belum ada.
  Future<Directory> skinDir(String id) async {
    final d = Directory('${(await dir()).path}/$id');
    await d.create(recursive: true);
    return d;
  }

  Future<Directory> dir() async {
    final d = await _root();
    await d.create(recursive: true);
    return d;
  }

  /// Skin dari manifest terakhir; [] bila belum ada/rusak.
  Future<List<SkinDef>> cachedSkins() async {
    final json = await readManifest();
    if (json == null) return const [];
    return parseRemoteSkins(json);
  }

  Future<Uint8List?> readAsset(String id, String relPath) async {
    try {
      final f = File('${(await dir()).path}/$id/$relPath');
      if (!await f.exists()) return null;
      return await f.readAsBytes();
    } catch (err) {
      debugPrint('skin cache: baca $id/$relPath gagal ($err)');
      return null;
    }
  }

  /// Tulis atomik: `.part` lalu rename.
  Future<void> writeAsset(String id, String relPath, Uint8List bytes) async {
    try {
      final target = File('${(await skinDir(id)).path}/$relPath');
      await target.parent.create(recursive: true);
      final part = File('${target.path}.part');
      await part.writeAsBytes(bytes, flush: true);
      await part.rename(target.path);
    } catch (err) {
      debugPrint('skin cache: tulis $id/$relPath gagal ($err)');
    }
  }

  /// Hapus direktori skin yang id-nya tidak ada di manifest terbaru.
  Future<void> gc(Set<String> keepIds) async {
    try {
      final root = await dir();
      await for (final e in root.list()) {
        if (e is! Directory) continue;
        final id = e.uri.pathSegments.where((s) => s.isNotEmpty).last;
        if (keepIds.contains(id)) continue;
        await e.delete(recursive: true);
      }
    } catch (err) {
      debugPrint('skin cache: gc gagal ($err)');
    }
  }

  Future<String?> readEtag() async {
    try {
      final f = File('${(await dir()).path}/$_etagFile');
      if (!await f.exists()) return null;
      final s = (await f.readAsString()).trim();
      return s.isEmpty ? null : s;
    } catch (_) {
      return null;
    }
  }

  Future<void> writeEtag(String etag) async {
    try {
      await File('${(await dir()).path}/$_etagFile').writeAsString(etag);
    } catch (err) {
      debugPrint('skin cache: tulis etag gagal ($err)');
    }
  }

  Future<String?> readManifest() async {
    try {
      final f = File('${(await dir()).path}/$_manifestFile');
      if (!await f.exists()) return null;
      return await f.readAsString();
    } catch (_) {
      return null;
    }
  }

  Future<void> writeManifest(String json) async {
    try {
      await File('${(await dir()).path}/$_manifestFile')
          .writeAsString(json, flush: true);
    } catch (err) {
      debugPrint('skin cache: tulis manifest gagal ($err)');
    }
  }
}
