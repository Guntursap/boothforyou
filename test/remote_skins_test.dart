import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:boothforyou/core/catalogue/catalogue_repository.dart';
import 'package:boothforyou/core/catalogue/models.dart';
import 'package:boothforyou/core/catalogue/remote_skins.dart';
import 'package:boothforyou/core/catalogue/skin_cache.dart';
import 'package:boothforyou/core/catalogue/skin_sync.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Manifest + aset API lalu sinkronisasinya ke cache disk. Jaringan selalu
/// MockClient; sistem file memakai direktori temporer.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final bytes = <String, Uint8List>{
    'remote_chill': Uint8List.fromList(utf8.encode('chill-pattern-bytes')),
    'remote_harvest': Uint8List.fromList(utf8.encode('harvest-pattern-bytes')),
  };

  String sha(List<int> b) => sha256.convert(b).toString();

  Map<String, dynamic> skinBody(String id, {String? theme}) => {
        'id': id,
        'name': 'Remote $id',
        'theme': theme ?? (id == 'remote_chill' ? 'remote' : 'thanksgiving'),
        'isPro': false,
        'pattern': {'kind': 'tile', 'asset': 'pattern.webp'},
      };

  Map<String, dynamic> entry(String id) => {
        'skin': skinBody(id),
        'assets': {'pattern.webp': sha(bytes[id]!)},
      };

  String manifestJson([List<String> ids = const ['remote_chill', 'remote_harvest']]) =>
      jsonEncode({
        'schemaVersion': 1,
        'version': 'v1',
        'skins': [for (final id in ids) entry(id)],
      });

  Directory tempRoot() {
    final d = Directory.systemTemp.createTempSync('skin_cache_test');
    addTearDown(() => d.deleteSync(recursive: true));
    return d;
  }

  http.Client okClient({int manifestStatus = 200, String? manifest}) =>
      MockClient((req) async {
        if (req.url.path == '/v1/skins') {
          if (manifestStatus != 200) return http.Response('boom', manifestStatus);
          return http.Response.bytes(utf8.encode(manifest ?? manifestJson()), 200,
              headers: {'etag': '"v1"'});
        }
        final id = req.url.pathSegments[2];
        return http.Response.bytes(bytes[id]!, 200);
      });

  test('parse menulis ulang asset dan membuang entri rusak', () {
    final skins = parseRemoteSkins(manifestJson());
    expect(skins, hasLength(2));
    final chill = skins.firstWhere((s) => s.id == 'remote_chill');
    expect((chill.raw['pattern'] as Map)['asset'],
        'remote://remote_chill/pattern.webp');
    expect(chill.theme, 'remote');

    final broken = jsonEncode({
      'schemaVersion': 1,
      'skins': [
        entry('remote_chill'),
        {
          'skin': skinBody('bad_rel', theme: 'remote'),
          'assets': {'../evil.webp': sha(const [1])},
        },
        {
          'skin': skinBody('bad_sha', theme: 'remote'),
          'assets': {'pattern.webp': 'abc'},
        },
        {
          'skin': skinBody('Bad-Id', theme: 'remote'),
          'assets': {'pattern.webp': sha(const [2])},
        },
      ],
    });
    expect([for (final s in parseRemoteSkins(broken)) s.id], ['remote_chill']);

    expect(parseRemoteSkins('{"schemaVersion":2,"skins":[]}'), isEmpty);
    expect(parseRemoteSkins('bukan json'), isEmpty);
  });

  test('sync mengunduh aset, menulis etag, dan bisa dibaca cache', () async {
    final root = tempRoot();
    final cache = SkinCache(root: () async => root);
    final sync = SkinSync(base: 'http://api.test', cache: cache, client: okClient());
    addTearDown(sync.close);

    expect(await sync.run(), isTrue);
    expect(await cache.readEtag(), '"v1"');
    final cached = await cache.cachedSkins();
    expect([for (final s in cached) s.id], ['remote_chill', 'remote_harvest']);
    expect(await cache.readAsset('remote_chill', 'pattern.webp'),
        bytes['remote_chill']);
  });

  test('304 dan error server tidak mengubah cache lama', () async {
    final root = tempRoot();
    final cache = SkinCache(root: () async => root);
    final first = SkinSync(base: 'http://api.test', cache: cache, client: okClient());
    addTearDown(first.close);
    expect(await first.run(), isTrue);

    final notModified = SkinSync(
      base: 'http://api.test',
      cache: cache,
      client: MockClient((req) async => http.Response('', 304)),
    );
    addTearDown(notModified.close);
    expect(await notModified.run(), isFalse);
    expect(await cache.readEtag(), '"v1"');
    expect(await cache.readAsset('remote_chill', 'pattern.webp'),
        bytes['remote_chill']);

    final failing = SkinSync(
      base: 'http://api.test',
      cache: cache,
      client: okClient(manifestStatus: 500),
    );
    addTearDown(failing.close);
    expect(await failing.run(), isFalse);
    expect(await cache.cachedSkins(), hasLength(2));

    final empty = SkinSync(base: '', cache: cache);
    addTearDown(empty.close);
    expect(await empty.run(), isFalse);
  });

  test('skin yang hilang dari manifest dibersihkan dari disk', () async {
    final root = tempRoot();
    final cache = SkinCache(root: () async => root);
    final first = SkinSync(base: 'http://api.test', cache: cache, client: okClient());
    addTearDown(first.close);
    expect(await first.run(), isTrue);

    final shrink = SkinSync(
      base: 'http://api.test',
      cache: cache,
      client: okClient(manifest: manifestJson(['remote_chill'])),
    );
    addTearDown(shrink.close);
    expect(await shrink.run(), isTrue);

    final cached = await cache.cachedSkins();
    expect([for (final s in cached) s.id], ['remote_chill']);
    expect(Directory('${await cache.dir()}/remote_harvest').existsSync(), isFalse);
  });

  test('skin unduhan hanya menambah id yang belum ada di bundled', () async {
    final bundled = await loadCatalogue();
    expect(bundled.skins, hasLength(94));
    expect(bundled.skinThemes, isNot(contains('remote')));

    SkinDef remote(String id) => SkinDef.fromJson({
          'id': id,
          'name': 'Remote $id',
          'theme': 'remote',
        });

    final merged = await loadCatalogue(
      extraSkins: [remote('plain'), remote('remote_x')],
    );
    expect(merged.skins, hasLength(95));
    // Id bundled menang: body API tidak menimpa skin bawaan.
    expect(merged.skinById('plain')!.name, bundled.skinById('plain')!.name);
    expect(merged.skinById('remote_x'), isNotNull);
    // Theme placeholder API ('remote') tidak jadi kategori sendiri: skin
    // unduhan masuk 'basic' dan ditandai remote.
    expect(merged.skinThemes, isNot(contains('remote')));
    final x = merged.skinById('remote_x')!;
    expect(x.theme, 'basic');
    expect(x.isRemote, isTrue);
    expect(merged.skinById('plain')!.isRemote, isFalse);
  });

  test('theme unduhan yang sudah ada tetap dipakai', () async {
    final merged = await loadCatalogue(
      extraSkins: [
        SkinDef.fromJson(
          {'id': 'remote_h', 'name': 'Harvest', 'theme': 'thanksgiving'},
        ),
      ],
    );
    expect(merged.skinById('remote_h')!.theme, 'thanksgiving');
    expect(merged.skinById('remote_h')!.isRemote, isTrue);
  });

  test('filterSkinsByTheme menyaring tanpa mengubah urutan', () {
    final skins = [
      SkinDef.fromJson({'id': 'a', 'name': 'A', 'theme': 'batik'}),
      SkinDef.fromJson({'id': 'b', 'name': 'B', 'theme': 'holiday'}),
      SkinDef.fromJson({'id': 'c', 'name': 'C', 'theme': 'batik'}),
    ];
    expect([for (final s in filterSkinsByTheme(skins, 'batik')) s.id], ['a', 'c']);
    expect(filterSkinsByTheme(skins, 'all'), hasLength(3));
    expect(filterSkinsByTheme(skins, 'missing'), isEmpty);
    final remote = SkinDef.fromJson({
      'id': 'r',
      'name': 'R',
      'theme': 'batik',
    });
    final mixed = [
      ...skins,
      SkinDef(
        id: remote.id,
        name: remote.name,
        theme: remote.theme,
        isPro: false,
        isRemote: true,
        raw: remote.raw,
      ),
    ];
    expect(
      [for (final s in filterSkinsByTheme(mixed, downloadedSkinFilterId)) s.id],
      ['r'],
    );
  });
}
