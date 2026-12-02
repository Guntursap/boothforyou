import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Durable per-project photo storage: one folder per project under the app
/// support dir (not the cache dir, which Android may clear), one file per
/// slot (`slot0.jpg`, `slot1.png`, ...).
///
/// The editor keeps its own `File`s while the session runs; this class only
/// mirrors them so reopening a project restores the photos.
class ProjectPhotos {
  ProjectPhotos(this.root);

  /// `<app support>/projects`.
  static Future<ProjectPhotos> open() async => ProjectPhotos(
      Directory('${(await getApplicationSupportDirectory()).path}/projects'));

  final Directory root;

  Directory _dir(String projectId) =>
      Directory('${root.path}/$projectId');

  /// Copies [photos] into the project folder and returns the slot file
  /// names (`''` for empty slots). Files of slots that were cleared or no
  /// longer exist are deleted.
  Future<List<String>> sync(String projectId, List<File?> photos) async {
    final dir = _dir(projectId);
    if (photos.every((f) => f == null)) {
      await delete(projectId);
      return List<String>.filled(photos.length, '');
    }
    if (!await dir.exists()) await dir.create(recursive: true);
    final names = <String>[];
    for (var i = 0; i < photos.length; i++) {
      final src = photos[i];
      if (src == null) {
        names.add('');
        continue;
      }
      final name = 'slot$i${_ext(src.path)}';
      final dest = File('${dir.path}/$name');
      if (src.path != dest.path) await src.copy(dest.path);
      names.add(name);
    }
    // Drop slot files the current layout no longer uses.
    final keep = names.where((n) => n.isNotEmpty).toSet();
    await for (final e in dir.list()) {
      if (e is! File) continue;
      if (!keep.contains(e.uri.pathSegments.last)) {
        try {
          await e.delete();
        } catch (_) {}
      }
    }
    return names;
  }

  /// Files that still exist, in slot order; missing ones come back null.
  Future<List<File?>> load(String projectId, List<String> names) async {
    final dir = _dir(projectId);
    return [
      for (final n in names)
        if (n.isEmpty) null else _existing(File('${dir.path}/$n')),
    ];
  }

  /// Duplikat: the copy gets its own folder with the same files.
  Future<void> copy(String fromId, String toId) async {
    final src = _dir(fromId);
    if (!await src.exists()) return;
    final dest = _dir(toId);
    await dest.create(recursive: true);
    await for (final e in src.list()) {
      if (e is! File) continue;
      await e.copy('${dest.path}/${e.uri.pathSegments.last}');
    }
  }

  /// Project deleted: its photos go with it.
  Future<void> delete(String projectId) async {
    final dir = _dir(projectId);
    if (await dir.exists()) {
      try {
        await dir.delete(recursive: true);
      } catch (_) {}
    }
  }

  static File? _existing(File f) => f.existsSync() ? f : null;

  static String _ext(String path) {
    final dot = path.lastIndexOf('.');
    if (dot < 0 || dot < path.length - 6) return '.jpg';
    return path.substring(dot);
  }
}
