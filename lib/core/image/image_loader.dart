import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import '../catalogue/remote_skins.dart';
import '../catalogue/skin_cache.dart';

/// Sumber gambar layer/tile. Widget hanya panggil [load]; IO + cache
/// milik implementasi ini, bukan `State` widget.
///
/// Konvensi path: aset bundled berawalan `assets/` dibaca lewat
/// `rootBundle`; `remote://<id>/<relpath>` dibaca dari [SkinCache] lokal
/// (diunduh sebelumnya oleh `SkinSync`), jadi render tidak pernah menunggu
/// jaringan. Path lain -> null.
abstract class AssetImageLoader {
  Future<ui.Image?> load(String path);
  void clear();
}

Future<ui.Image> decodeUiImage(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  return (await codec.getNextFrame()).image;
}

/// Loader produksi: bundled + skin unduhan yang sudah ada di cache.
class AppImageLoader implements AssetImageLoader {
  const AppImageLoader();

  static const _maxEntries = 24;
  static final Map<String, ui.Image> _cache = {};

  @override
  Future<ui.Image?> load(String path) async {
    final hit = _cache.remove(path);
    if (hit != null) {
      _cache[path] = hit; // MRU: yang terakhir dipakai bertahan.
      return hit;
    }
    final img = await _decode(path);
    if (img == null) return null;
    if (_cache.length >= _maxEntries) {
      // Buang referensi saja; ui.Image native dibebaskan GC.
      _cache.remove(_cache.keys.first);
    }
    _cache[path] = img;
    return img;
  }

  Future<ui.Image?> _decode(String path) async {
    try {
      if (path.startsWith(remoteAssetScheme)) {
        final rest = path.substring(remoteAssetScheme.length);
        final slash = rest.indexOf('/');
        if (slash <= 0 || slash == rest.length - 1) return null;
        final bytes = await SkinCache.instance
            .readAsset(rest.substring(0, slash), rest.substring(slash + 1));
        return bytes == null ? null : await decodeUiImage(bytes);
      }
      final data = await rootBundle.load(path);
      return await decodeUiImage(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    } catch (_) {
      return null;
    }
  }

  @override
  void clear() {
    for (final img in _cache.values) {
      img.dispose();
    }
    _cache.clear();
  }
}

/// Loader bundled-only. Dipakai test/preview yang tidak boleh menyentuh
/// cache disk.
class BundledImageLoader implements AssetImageLoader {
  const BundledImageLoader();

  @override
  Future<ui.Image?> load(String path) async {
    try {
      final data = await rootBundle.load(path);
      return await decodeUiImage(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    } catch (_) {
      return null;
    }
  }

  @override
  void clear() {}
}
