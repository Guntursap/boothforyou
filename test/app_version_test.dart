import 'package:boothforyou/core/update/app_version.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tag v0.0.2+2 lebih baru dari 0.0.1+1', () {
    final older = AppVersion.tryParseTag('0.0.1+1')!;
    final newer = AppVersion.tryParseTag('v0.0.2+2')!;
    expect(newer.isNewerThan(older), isTrue);
    expect(older.isNewerThan(newer), isFalse);
  });

  test('tag tanpa +build: build 0 dan X.Y.Z utuh', () {
    final v = AppVersion.tryParseTag('v1.2.3')!;
    expect((v.major, v.minor, v.patch, v.build), (1, 2, 3, 0));
    expect(v.versionName, '1.2.3');
  });

  test('versi lebih tinggi tapi build lebih rendah ditolak', () {
    final current = AppVersion.tryParseTag('0.0.5+7')!;
    final candidate = AppVersion.tryParseTag('v0.0.6+6')!;
    expect(candidate.isNewerThan(current), isFalse);
  });

  test('versi sama, build lebih tinggi lebih baru', () {
    final current = AppVersion.tryParseTag('0.0.1+1')!;
    final candidate = AppVersion.tryParseTag('v0.0.1+2')!;
    expect(candidate.isNewerThan(current), isTrue);
    expect(current.isNewerThan(candidate), isFalse);
  });

  test('tag invalid -> null', () {
    expect(AppVersion.tryParseTag('v1.2'), isNull);
    expect(AppVersion.tryParseTag('release-1'), isNull);
    expect(AppVersion.tryParseTag('1.2.3.4'), isNull);
    expect(AppVersion.tryParseTag('v1.2.3-beta'), isNull);
  });

  test('fromPackage parse version + buildNumber', () {
    final v = AppVersion.fromPackage('0.0.2', '2')!;
    expect(v.versionName, '0.0.2');
    expect(v.build, 2);
    expect(AppVersion.fromPackage('0.0.2-beta', '2'), isNull);
    expect(AppVersion.fromPackage('0.0.2', 'x'), isNull);
  });
}
