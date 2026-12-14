import 'dart:io';

import 'package:boothforyou/data/repositories/project_photos.dart';
import 'package:boothforyou/features/settings/settings_io.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('appStorageUsedBytes', () {
    late Directory tempRoot, docs, support;

    setUp(() async {
      tempRoot = await Directory.systemTemp.createTemp('boothforyou_storage_');
      docs = await Directory('${tempRoot.path}/docs').create();
      support = await Directory('${tempRoot.path}/support').create();
    });
    tearDown(() async {
      if (await tempRoot.exists()) await tempRoot.delete(recursive: true);
    });

    Future<int> used() => appStorageUsedBytes(
          documents: () async => docs,
          supportProjects: () async =>
              Directory('${support.path}/projects'),
        );

    test('menjumlahkan dokumen + foto proyek + databases', () async {
      await File('${docs.path}/meta.json').writeAsBytes(List.filled(100, 0));
      await Directory('${tempRoot.path}/databases').create();
      await File('${tempRoot.path}/databases/app.db')
          .writeAsBytes(List.filled(50, 0));
      await Directory('${support.path}/projects/p1').create(recursive: true);
      await File('${support.path}/projects/p1/slot0.jpg')
          .writeAsBytes(List.filled(1000, 0));

      expect(await used(), 1150);
    });

    test('mengabaikan aset Flutter di documents dir', () async {
      await Directory('${docs.path}/flutter_assets').create();
      await File('${docs.path}/flutter_assets/AssetManifest.bin')
          .writeAsBytes(List.filled(500000, 0));
      await File('${docs.path}/kernel_blob.bin')
          .writeAsBytes(List.filled(30, 0));

      expect(await used(), 30);
    });

    test('menghapus folder proyek menurunkan total', () async {
      final photos = ProjectPhotos(Directory('${support.path}/projects'));
      final dir = Directory('${support.path}/projects/p1');
      await dir.create(recursive: true);
      await File('${dir.path}/slot0.jpg').writeAsBytes(List.filled(2000, 0));
      final before = await used();
      expect(before, 2000);

      await photos.delete('p1');

      expect(await used(), before - 2000);
    });
  });
}
