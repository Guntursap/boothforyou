import 'dart:io';

import 'package:boothforyou/data/repositories/project_photos.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory tmp;
  late ProjectPhotos photos;

  File src(String name) {
    final f = File('${tmp.path}/in/$name');
    f.createSync(recursive: true);
    f.writeAsBytesSync([1, 2, 3]);
    return f;
  }

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('project_photos_test');
    photos = ProjectPhotos(Directory('${tmp.path}/projects'));
  });

  tearDown(() => tmp.deleteSync(recursive: true));

  test('sync copies slot files into the project folder', () async {
    final names = await photos.sync('p1', [src('a.png'), null, src('c.jpg')]);
    expect(names, ['slot0.png', '', 'slot2.jpg']);
    final loaded = await photos.load('p1', names);
    expect(loaded.map((f) => f?.lengthSync()), [3, null, 3]);
  });

  test('replacing a slot drops the old file', () async {
    await photos.sync('p1', [src('a.png')]);
    final names = await photos.sync('p1', [src('b.jpg')]);
    expect(names, ['slot0.jpg']);
    final dir = Directory('${tmp.path}/projects/p1');
    expect([for (final e in dir.listSync()) e.uri.pathSegments.last],
        ['slot0.jpg']);
  });

  test('clearing every slot removes the project folder', () async {
    await photos.sync('p1', [src('a.png')]);
    final names = await photos.sync('p1', [null, null]);
    expect(names, ['', '']);
    expect(Directory('${tmp.path}/projects/p1').existsSync(), isFalse);
  });

  test('duplicate and delete work on the folder', () async {
    await photos.sync('p1', [src('a.png')]);
    await photos.copy('p1', 'p2');
    expect((await photos.load('p2', ['slot0.png'])).single, isNotNull);
    await photos.delete('p1');
    expect(Directory('${tmp.path}/projects/p1').existsSync(), isFalse);
  });
}
