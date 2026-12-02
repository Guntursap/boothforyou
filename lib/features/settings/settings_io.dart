import 'dart:io';

import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

const settingsStoreUrl =
    'https://play.google.com/store/apps/details?id=com.boothforyou.app';
const settingsPrivacyUrl = 'https://anggastudio.dev/privacy/jembooth';
const settingsTermsUrl = 'https://play.google.com/intl/en/about/play-terms/';

/// Buka URL di aplikasi eksternal; gagal senyap.
Future<void> openExternalUrl(String url) async {
  final uri = Uri.parse(url);
  try {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {}
}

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

/// Pemakaian disk: dokumen + database + cache temporer.
Future<String> storageUsedLabel() async {
  try {
    final docs = await getApplicationDocumentsDirectory();
    var total = await _dirBytes(docs);
    try {
      total += await _dirBytes(Directory('${docs.parent.path}/databases'));
    } catch (_) {}
    try {
      total += await _dirBytes(await getTemporaryDirectory());
    } catch (_) {}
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
