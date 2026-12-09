import 'package:flutter_test/flutter_test.dart';
import 'package:boothforyou/core/render/photo_adjust.dart';
import 'package:boothforyou/data/models/project.dart';
import 'package:boothforyou/data/models/project_look.dart';
import 'package:boothforyou/data/repositories/project_store.dart';

void main() {
  test('memory store round-trips projects in order', () async {
    final store = MemoryProjectStore();
    expect(store.load(), isEmpty);
    final now = DateTime(2026, 11, 28);
    final a = Project(
        id: 'a',
        name: 'A',
        templateId: 't1',
        createdAt: now,
        updatedAt: now);
    final b = Project(
        id: 'b',
        name: 'B',
        templateId: 't2',
        createdAt: now,
        updatedAt: now);
    await store.save([a, b]);
    final loaded = store.load();
    expect([for (final p in loaded) p.id], ['a', 'b']);
    expect(loaded.first.name, 'A');
  });

  test('memory store seed is isolated from later saves', () async {
    final seeded = MemoryProjectStore([
      Project(
          id: 's',
          name: 'S',
          templateId: 't',
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1)),
    ]);
    await seeded.save([]);
    expect(seeded.load(), isEmpty);
  });

  test('project copy helpers keep identity rules', () {
    final p = Project(
        id: 'p1',
        name: 'N',
        templateId: 't',
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1));
    expect(p.duplicated(0).id, isNot(p.id));
    expect(p.duplicated(0).name, p.name);
    expect(p.renamed('M').name, 'M');
    expect(p.renamed('M').id, p.id);
    expect(p.touched(photoCount: 3).photoCount, 3);
  });

  test('photo names survive JSON and the copy helpers', () {
    final p = Project(
        id: 'p1',
        name: 'N',
        templateId: 't',
        createdAt: DateTime(2026, 1, 1),
        photoCount: 2,
        photoNames: const ['slot0.jpg', '', 'slot2.png'],
        crops: const ['2.00|0.10|0.00', '', '1.00|-0.20|0.30']);
    final round = Project.fromJson(p.toJson());
    expect(round.photoNames, p.photoNames);
    expect(round.crops, p.crops);
    expect(round.touched(photoCount: 2).photoNames, p.photoNames);
    expect(p.renamed('M').photoNames, p.photoNames);
    expect(p.touched(photoNames: const ['', 'slot1.jpg']).photoNames,
        ['', 'slot1.jpg']);
    expect(p.touched(crops: const ['1.00|0.00|0.00']).crops,
        ['1.00|0.00|0.00']);
  });

  test('look survives JSON and the copy helpers', () {
    const look = ProjectLook(
      slots: [
        SlotLook(
            filterId: 'noir',
            mirrored: true,
            adjust: PhotoAdjust(brightness: 0.3, vignette: 0.2)),
      ],
      caption: 'Halo',
      background: '#ffd666',
      captionColor: '#1a1718',
    );
    final p = Project(
        id: 'p1',
        name: 'N',
        templateId: 't',
        createdAt: DateTime(2026, 1, 1),
        look: look);

    final round = Project.fromJson(p.toJson());
    expect(round.look.caption, 'Halo');
    expect(round.look.slots.single.filterId, 'noir');
    expect(round.look.slots.single.mirrored, isTrue);
    expect(round.look.slots.single.adjust.brightness, 0.3);
    expect(round.look.slots.single.adjust.vignette, 0.2);
    expect(round.look.background, '#ffd666');
    expect(round.look.captionColor, '#1a1718');

    expect(p.touched(photoCount: 1).look.caption, 'Halo');
    expect(p.renamed('M').look.caption, 'Halo');
    expect(p.duplicated(0).look, same(look));
    expect(p.touched(look: ProjectLook.empty).look.slots, isEmpty);
  });

  test('rows without look fall back to the empty look', () {
    final p = Project(
        id: 'p1',
        name: 'N',
        templateId: 't',
        createdAt: DateTime(2026, 1, 1));
    final raw = p.toJson()..remove('look');
    final round = Project.fromJson(raw);
    expect(round.look, ProjectLook.empty);
    expect(round.look.slots, isEmpty);
    expect(round.look.caption, isNull);
  });
}
