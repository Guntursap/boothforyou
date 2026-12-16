import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'app_version.dart';
import 'update_models.dart';

/// `owner/name`; apa pun selain ini = fitur mati.
const updateRepoPattern = r'^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$';

const _maxApkSize = 1024 * 1024 * 1024;
const _maxNotes = 20000;
const _githubJson = 'application/vnd.github+json';
const _userAgent = 'BoothForYou';

final _repoRe = RegExp(updateRepoPattern);
final _digestRe = RegExp(r'^sha256:[0-9a-f]{64}$');
final _tagShaRe = RegExp(r'^sha256:');

const _apkHosts = {
  'github.com',
  'objects.githubusercontent.com',
  'release-assets.githubusercontent.com',
};

/// Host yang boleh menyajikan APK (URL awal dan setiap `Location` redirect).
bool isAllowedApkHost(Uri uri) =>
    uri.scheme == 'https' && _apkHosts.contains(uri.host);

/// Rilis non-draft/non-prerelease terbaru yang punya asset APK valid dan
/// lebih baru dari [current]; null bila tidak ada kandidat.
Future<AppRelease?> fetchLatestRelease({
  required http.Client client,
  required String repo,
  required AppVersion current,
}) async {
  if (!_repoRe.hasMatch(repo)) return null;
  final uri =
      Uri.parse('https://api.github.com/repos/$repo/releases?per_page=20');

  final http.Response res;
  try {
    res = await client.get(uri, headers: const {
      'Accept': _githubJson,
      'User-Agent': _userAgent,
      'Cache-Control': 'no-cache',
    }).timeout(const Duration(seconds: 10));
  } on TimeoutException {
    throw const UpdateException(UpdateError.network, 'timeout');
  } on Exception catch (e) {
    throw UpdateException(UpdateError.network, '$e');
  }
  if (res.statusCode != 200) {
    throw UpdateException(UpdateError.server, 'HTTP ${res.statusCode}');
  }

  final Object? decoded;
  try {
    decoded = jsonDecode(res.body);
  } on FormatException catch (e) {
    throw UpdateException(UpdateError.server, 'json: ${e.message}');
  }
  if (decoded is! List) {
    throw const UpdateException(UpdateError.server, 'bukan array');
  }

  AppRelease? best;
  AppVersion? bestVersion;
  for (final item in decoded) {
    if (item is! Map) continue;
    if (item['draft'] == true || item['prerelease'] == true) continue;
    final tag = item['tag_name'];
    if (tag is! String) continue;
    final version = AppVersion.tryParseTag(tag);
    if (version == null || !version.isNewerThan(current)) continue;
    if (bestVersion != null && !version.isNewerThan(bestVersion)) continue;

    final asset = _apkAsset(item['assets']);
    if (asset == null) continue;
    bestVersion = version;
    best = AppRelease(
      tag: tag,
      versionName: version.versionName,
      buildNumber: version.build,
      notes: _notes(item['body']),
      apkUrl: asset.url,
      apkSize: asset.size,
      sha256: asset.digest,
    );
  }
  return best;
}

class _Asset {
  const _Asset(this.url, this.size, this.digest);
  final Uri url;
  final int size;
  final String digest;
}

/// Asset `.apk` pertama yang lengkap: ukuran wajar, digest SHA-256, URL https
/// di github.com.
_Asset? _apkAsset(Object? assets) {
  if (assets is! List) return null;
  for (final asset in assets) {
    if (asset is! Map) continue;
    final name = asset['name'];
    if (name is! String || !name.toLowerCase().endsWith('.apk')) continue;
    final size = asset['size'];
    if (size is! int || size <= 0 || size > _maxApkSize) continue;
    final digest = asset['digest'];
    if (digest is! String || !_digestRe.hasMatch(digest)) continue;
    final rawUrl = asset['browser_download_url'];
    if (rawUrl is! String) continue;
    final url = Uri.tryParse(rawUrl);
    if (url == null || url.scheme != 'https' || url.host != 'github.com') {
      continue;
    }
    return _Asset(url, size, digest.replaceFirst(_tagShaRe, ''));
  }
  return null;
}

String _notes(Object? body) {
  if (body is! String) return '';
  return body.length > _maxNotes ? body.substring(0, _maxNotes) : body;
}
