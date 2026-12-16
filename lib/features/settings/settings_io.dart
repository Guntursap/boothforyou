import 'dart:io';

import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/repositories/project_photos.dart';

/// Repo cadangan untuk link bagikan bila `APP_UPDATE_REPO` kosong.
const settingsFallbackRepo = 'Guntursap/boothforyou';

/// Link bagikan aplikasi: halaman rilis APK di GitHub, bukan Play Store
/// (app tidak dipasarkan di sana).
String settingsShareUrl(String repo) =>
    'https://github.com/${repo.isEmpty ? settingsFallbackRepo : repo}/releases';

/// `versi (build)` dari package info, string kosong bila gagal.
Future<String> appVersionLabel() async {
  try {
    final info = await PackageInfo.fromPlatform();
    return '${info.version} (${info.buildNumber})';
  } catch (_) {
    return '';
  }
}

Future<int> _dirBytes(Directory dir) async {
  var total = 0;
  try {
    await for (final e in dir.list(recursive: true)) {
      if (e is File) total += await e.length();
    }
  } catch (_) {}
  return total;
}

Future<Directory> _projectPhotosRoot() async =>
    (await ProjectPhotos.open()).root;

/// Flutter menaruh aset bundled (dan snapshot debug) di documents dir; itu
/// bagian dari APK, bukan data pengguna, jadi tidak dihitung.
bool _isFlutterInjected(String name) =>
    name == 'flutter_assets' || name.startsWith('res_timestamp-');

/// Byte isi [dir] minus entri yang disuntik Flutter (top-level saja).
Future<int> _userDataBytes(Directory dir) async {
  var total = 0;
  try {
    await for (final e in dir.list()) {
      if (_isFlutterInjected(e.path.split('/').last)) continue;
      total += e is File
          ? await e.length()
          : await _dirBytes(Directory(e.path));
    }
  } catch (_) {}
  return total;
}

/// Total byte data persisten aplikasi: dokumen (tanpa aset Flutter) +
/// foto proyek (support directory) + databases. Cache temporer sengaja
/// tidak dihitung karena OS dapat membersihkannya kapan saja.
Future<int> appStorageUsedBytes({
  Future<Directory> Function() documents = getApplicationDocumentsDirectory,
  Future<Directory> Function() supportProjects = _projectPhotosRoot,
}) async {
  var total = 0;
  Directory? docs;
  try {
    docs = await documents();
    total += await _userDataBytes(docs);
  } catch (_) {}
  try {
    total += await _dirBytes(await supportProjects());
  } catch (_) {}
  if (docs != null) {
    try {
      total += await _dirBytes(Directory('${docs.parent.path}/databases'));
    } catch (_) {}
  }
  return total;
}

/// Pemakaian disk data persisten: dokumen + foto proyek (support) +
/// databases.
Future<String> storageUsedLabel() async {
  try {
    final total = await appStorageUsedBytes();
    if (total < 1024) return '$total B';
    if (total < 1024 * 1024) {
      return '${(total / 1024).toStringAsFixed(1)} KB';
    }
    return '${(total / (1024 * 1024)).toStringAsFixed(1)} MB';
  } catch (_) {
    return '';
  }
}

Future<void> clearTempCache() async {
  try {
    final dir = await getTemporaryDirectory();
    await for (final e in dir.list()) {
      try {
        await e.delete(recursive: true);
      } catch (_) {}
    }
  } catch (_) {}
}
