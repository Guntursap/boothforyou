import 'dart:convert';
import 'dart:io';

import 'package:boothforyou/core/catalogue/catalogue_repository.dart';
import 'package:boothforyou/core/env/app_env.dart';
import 'package:boothforyou/core/filter/lut_filter.dart';
import 'package:boothforyou/data/models/project.dart';
import 'package:boothforyou/data/repositories/project_photos.dart';
import 'package:boothforyou/data/repositories/project_store.dart';
import 'package:boothforyou/features/editor/editor_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8DwHwAFAAH/'
  'q842iQAAAABJRU5ErkJggg==',
);

const _env = AppEnv(
    catalogUrl: '', sentryDsn: '', sentryTracesRate: 0, debugOverlay: false);

void main() {
  testWidgets('reopening a project restores its saved slots', (tester) async {
    final tmp = Directory.systemTemp.createTempSync('editor_restore');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final photos = ProjectPhotos(Directory('${tmp.path}/projects'));
    final src = File('${tmp.path}/in.png')..writeAsBytesSync(_png);
    await tester.runAsync(() => photos.sync('p1', [src, null]));

    final catalogue = await tester.runAsync(loadCatalogue);
    final template = catalogue!.templateById('strip_duo_2')!;
    final project = Project(
      id: 'p1',
      name: 'N',
      templateId: template.id,
      createdAt: DateTime(2026, 1, 1),
      photoCount: 1,
      photoNames: const ['slot0.png', ''],
      crops: const ['2.00|0.10|0.00', ''],
    );

    await tester.pumpWidget(ProviderScope(
      overrides: [
        projectStoreProvider.overrideWithValue(MemoryProjectStore([project])),
      ],
      child: MaterialApp(
        home: EditorPage(
          env: _env,
          catalogue: catalogue,
          template: template,
          projectId: 'p1',
          photos: photos,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    // Slot 0 filled from disk with its saved framing, slot 1 still empty.
    expect(
      find.byWidgetPredicate((w) =>
          w is FilteredPhoto && w.crop.key == '2.00|0.10|0.00'),
      findsOneWidget,
    );
  });
}
