import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Sumber gambar layer/tile. Widget hanya panggil [load]; IO + cache
/// milik implementasi ini, bukan `State` widget.
///
/// Konvensi path: bentuk bundled sudah membawa prefix `assets/`
/// (langsung `rootBundle`), bentuk remote (`borders/x.webp`) di-resolve
/// terhadap `catalogBase` dengan cache file di direktori temporer.
abstract class AssetImageLoader {
  Future<ui.Image?> load(String path);
  void clear();
}

Future<ui.Image> decodeUiImage(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  return (await codec.getNextFrame()).image;
}

/// Loader bundled-only. Dipakai tile skin dan default yang tidak remote.
class BundledImageLoader implements AssetImageLoader {
  const BundledImageLoader();

  @override
  Future<ui.Image?> load(String path) async {
    try {
      final data = await rootBundle.load(path);
      return decodeUiImage(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    } catch (_) {
      return null;
    }
  }

  @override
  void clear() {}
}

/// Loader katalog: coba bundled dulu, lalu remote + cache disk.
/// Cache memori hidup selama instance loader hidup — widget yang tidak
/// meng-inject loader berbagi satu instance per `catalogBase` (lihat
/// `TemplateLayers`), jadi perilaku cache lama tetap terjaga.
class CatalogueImageLoader implements AssetImageLoader {
  CatalogueImageLoader({
    this.catalogBase = '',
    this.bundled = const BundledImageLoader(),
    this.timeout = const Duration(seconds: 15),
  });

  final String catalogBase;
  final AssetImageLoader bundled;
  final Duration timeout;
  final Map<String, ui.Image> _mem = {};

  @override
  Future<ui.Image?> load(String path) async {
    final hit = _mem[path];
    if (hit != null) return hit;
    try {
      final img = await bundled.load(path);
      if (img != null) {
        _mem[path] = img;
        return img;
      }
    } catch (_) {}
    if (catalogBase.isEmpty) return null;
    try {
      final file = await _cachedFile(path);
      final img = await decodeUiImage(await file.readAsBytes());
      _mem[path] = img;
      return img;
    } catch (_) {
      return null;
    }
  }

  Future<File> _cachedFile(String path) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/layers/$path');
    if (await file.exists()) return file;
    final url =
        catalogBase.endsWith('/') ? '$catalogBase$path' : '$catalogBase/$path';
    final res = await http.get(Uri.parse(url)).timeout(timeout);
    if (res.statusCode != 200) throw StateError('layer 404');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(res.bodyBytes);
    return file;
  }

  @override
  void clear() => _mem.clear();
}
