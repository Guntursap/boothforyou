import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:boothforyou/core/catalogue/models.dart';
import 'package:boothforyou/data/models/project.dart';

void main() {
  test('bundled catalogue parses: layouts, aliases, paywall split', () {
    final raw =
        File('assets/templates/templates.json').readAsStringSync();
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final templates = ((json['templates'] as List?) ?? const [])
        .map((e) => LayoutTemplate.fromJson(e as Map<String, dynamic>))
        .toList();
    expect(templates.length, greaterThan(100));
    expect(templates.where((t) => !t.isPro).length, greaterThan(10));
    final byId = {for (final t in templates) t.id: t};
    final aliases =
        Map<String, String>.from(json['aliases'] as Map? ?? const {});
    expect(aliases['strip_floral_3'], 'strip_classic_3');
    expect(byId.containsKey('strip_floral_3'), isFalse);
  });

  test('caption {date} resolves', () {
    const c = CaptionDef(
        x: 0,
        y: 0,
        w: 1,
        h: 1,
        defaultText: '{date}',
        fontSize: 26,
        uppercase: true,
        align: 'center',
        useAccent: false);
    expect(c.resolve(DateTime(2026, 11, 2)), '02 NOV 2026');
  });
  test('legacy project rows migrate: photoCount 0, updatedAt=createdAt',
      () {
    final p = Project.fromJson({
      'id': 'p1',
      'name': 'Tanpa judul',
      'templateId': 'strip_duo_2',
      'createdAt': '2026-11-27T10:00:00.000',
    });
    expect(p.photoCount, 0);
    expect(p.updatedAt, p.createdAt);
    final touched = p.touched(photoCount: 2);
    expect(touched.photoCount, 2);
    expect(
        touched.toJson()['photoCount'], 2);
  });
}
