import 'dart:convert';
import 'dart:io';

import 'package:boothforyou/core/update/apk_download.dart';
import 'package:boothforyou/core/update/update_models.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _url =
    'https://github.com/owner/repo/releases/download/v0.0.2%2B2/app-release.apk';

void main() {
  late Directory tmp;
  final bytes = List<int>.generate(1000, (i) => i % 251);
  final digest = sha256.convert(bytes).toString();

  AppRelease release({String? sha, String url = _url}) => AppRelease(
        tag: 'v0.0.2+2',
        versionName: '0.0.2',
        buildNumber: 2,
        notes: '',
        apkUrl: Uri.parse(url),
        apkSize: bytes.length,
        sha256: sha ?? digest,
      );

  String? rangeHeader(http.Request req) {
    for (final e in req.headers.entries) {
      if (e.key.toLowerCase() == 'range') return e.value;
    }
    return null;
  }

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('bfy_update_test_');
  });

  tearDown(() {
    if (tmp.existsSync()) tmp.deleteSync(recursive: true);
  });

  test('download penuh menulis update.apk dengan bytes benar', () async {
    final requests = <http.Request>[];
    final client = MockClient((req) async {
      requests.add(req);
      return http.Response.bytes(bytes, 200);
    });
    final progress = <int>[];
    final file = await ApkDownloader(client: client, dir: tmp)
        .download(release(), onProgress: (r, _) => progress.add(r));

    expect(file.path, endsWith('update.apk'));
    expect(await file.readAsBytes(), bytes);
    expect(File('${tmp.path}/update.part').existsSync(), isFalse);
    expect(requests.single.url.toString(), _url);
    expect(progress.last, bytes.length);
  });

  test('digest salah -> file dihapus dan UpdateException(checksum)',
      () async {
    final client = MockClient((_) async => http.Response.bytes(bytes, 200));
    await expectLater(
      ApkDownloader(client: client, dir: tmp).download(
        release(sha: 'f' * 64),
        onProgress: (_, _) {},
      ),
      throwsA(isA<UpdateException>()
          .having((e) => e.error, 'error', UpdateError.checksum)),
    );
    expect(File('${tmp.path}/update.apk').existsSync(), isFalse);
    expect(File('${tmp.path}/update.part').existsSync(), isFalse);
    expect(File('${tmp.path}/meta.json').existsSync(), isFalse);
  });

  test('resume: .part + meta cocok -> Range header, 206 -> hasil benar',
      () async {
    File('${tmp.path}/update.part').writeAsBytesSync(bytes.sublist(0, 400));
    File('${tmp.path}/meta.json').writeAsStringSync(jsonEncode({
      'tag': 'v0.0.2+2',
      'sha256': digest,
      'size': bytes.length,
      'url': _url,
    }));
    final ranges = <String?>[];
    final client = MockClient((req) async {
      ranges.add(rangeHeader(req));
      return http.Response.bytes(
        bytes.sublist(400),
        206,
        headers: {'content-range': 'bytes 400-999/1000'},
      );
    });
    final file = await ApkDownloader(client: client, dir: tmp)
        .download(release(), onProgress: (_, _) {});
    expect(await file.readAsBytes(), bytes);
    expect(ranges, ['bytes=400-']);
  });

  test('redirect ke host tak diizinkan -> invalidApk tanpa request kedua',
      () async {
    var count = 0;
    final client = MockClient((_) async {
      count++;
      return http.Response.bytes(const [], 302,
          isRedirect: true,
          headers: {'location': 'https://evil.example/app.apk'});
    });
    await expectLater(
      ApkDownloader(client: client, dir: tmp)
          .download(release(), onProgress: (_, _) {}),
      throwsA(isA<UpdateException>()
          .having((e) => e.error, 'error', UpdateError.invalidApk)),
    );
    expect(count, 1);
  });

  test('update.apk valid tidak diunduh ulang', () async {
    File('${tmp.path}/update.apk').writeAsBytesSync(bytes);
    File('${tmp.path}/meta.json').writeAsStringSync(jsonEncode({
      'tag': 'v0.0.2+2',
      'sha256': digest,
      'size': bytes.length,
      'url': _url,
    }));
    final client = MockClient((_) async {
      throw StateError('tidak boleh ada request');
    });
    final file = await ApkDownloader(client: client, dir: tmp)
        .download(release(), onProgress: (_, _) {});
    expect(await file.readAsBytes(), bytes);
  });
}
