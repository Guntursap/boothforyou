import 'dart:convert';

import 'package:boothforyou/core/update/app_version.dart';
import 'package:boothforyou/core/update/github_releases.dart';
import 'package:boothforyou/core/update/update_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _sha =
    'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';
const _url =
    'https://github.com/owner/repo/releases/download/v0.0.2%2B2/app-release.apk';

Map<String, Object?> _release({
  required String tag,
  String? digest = 'sha256:$_sha',
  String name = 'app-release.apk',
  String url = _url,
  int size = 1000,
  String? body = 'Catatan rilis',
  bool draft = false,
  bool prerelease = false,
}) =>
    {
      'tag_name': tag,
      'draft': draft,
      'prerelease': prerelease,
      'body': body,
      'assets': [
        {
          'name': name,
          'size': size,
          'digest': digest,
          'browser_download_url': url,
        },
      ],
    };

MockClient _json(List<Object?> releases, {void Function(http.Request)? onReq}) =>
    MockClient((req) async {
      onReq?.call(req);
      return http.Response.bytes(
        utf8.encode(jsonEncode(releases)),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

void main() {
  final current = AppVersion.tryParseTag('0.0.1+1')!;
  const repo = 'owner/repo';

  test('pilih rilis tertinggi non-draft/non-prerelease', () async {
    http.Request? seen;
    final client = _json([
      _release(tag: 'v0.0.9+9', draft: true),
      _release(tag: 'v0.0.8+8', prerelease: true),
      _release(tag: 'v0.0.2+2', body: 'Catatan rilis'),
      _release(tag: 'v0.0.3+3'),
      _release(tag: 'v0.0.1+1'),
    ], onReq: (r) => seen = r);
    final r = await fetchLatestRelease(
      client: client,
      repo: repo,
      current: current,
    );
    expect(r, isNotNull);
    expect(r!.tag, 'v0.0.3+3');
    expect(r.versionName, '0.0.3');
    expect(r.buildNumber, 3);
    expect(r.apkSize, 1000);
    expect(r.sha256, _sha);
    expect(r.apkUrl, Uri.parse(_url));
    expect(seen!.url.path, '/repos/owner/repo/releases');
    expect(seen!.url.queryParameters['per_page'], '20');
    expect(seen!.headers['User-Agent'], 'BoothForYou');
  });

  test('release dengan digest/asset/url tidak valid dilewati', () async {
    final client = _json([
      _release(tag: 'v0.0.9+9', digest: null),
      _release(tag: 'v0.0.8+8', name: 'app-release.zip'),
      _release(tag: 'v0.0.7+7', url: 'https://evil.example/app.apk'),
      _release(tag: 'v0.0.6+6', size: 0),
      _release(tag: 'v0.0.5+5', digest: 'sha256:ABCDEF'),
    ]);
    final r = await fetchLatestRelease(
      client: client,
      repo: repo,
      current: current,
    );
    expect(r, isNull);
  });

  test('tidak ada versi lebih baru -> null', () async {
    final client = _json([
      _release(tag: 'v0.0.1+1'),
      _release(tag: 'v0.0.0+1'),
    ]);
    final r = await fetchLatestRelease(
      client: client,
      repo: repo,
      current: current,
    );
    expect(r, isNull);
  });

  test('HTTP 500 -> UpdateException(server)', () async {
    final client = MockClient((_) async => http.Response('', 500));
    await expectLater(
      fetchLatestRelease(client: client, repo: repo, current: current),
      throwsA(isA<UpdateException>()
          .having((e) => e.error, 'error', UpdateError.server)),
    );
  });

  test('repo invalid -> null tanpa request', () async {
    var called = false;
    final client = MockClient((_) async {
      called = true;
      return http.Response('[]', 200);
    });
    expect(
      await fetchLatestRelease(
          client: client, repo: 'bad repo', current: current),
      isNull,
    );
    expect(
      await fetchLatestRelease(
          client: client, repo: 'a/b/c', current: current),
      isNull,
    );
    expect(called, isFalse);
  });
}
