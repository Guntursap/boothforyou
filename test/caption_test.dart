import 'dart:convert';

import 'package:boothforyou/core/catalogue/catalogue_repository.dart';
import 'package:boothforyou/core/catalogue/models.dart';
import 'package:boothforyou/features/editor/editor_controller.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// polaroid_1 authors `uppercase: false`, so the pill reads "29 Nov 2026" —
/// the original app's casing on that layout.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('caption keeps the layout casing', () async {
    final templates =
        jsonDecode(
              await rootBundle.loadString('assets/templates/templates.json'),
            )
            as Map<String, dynamic>;
    final themes =
        jsonDecode(
              await rootBundle.loadString('assets/templates/skins/themes.json'),
            )
            as Map<String, dynamic>;
    final layout = LayoutTemplate.fromJson(
      (templates['templates'] as List).cast<Map<String, dynamic>>().firstWhere(
        (j) => j['id'] == 'polaroid_1',
      ),
    );
    final skin = SkinDef.fromJson(
      (themes['skins'] as List).cast<Map<String, dynamic>>().firstWhere(
        (j) => j['id'] == 'happy_thanksgiving',
      ),
    );
    final controller = EditorController(
      catalogue: Catalogue(
        templates: [layout],
        skins: [skin],
        filters: const [],
        events: const [],
        aliases: const {},
      ),
      template: layout,
      initialSkin: skin,
    );
    addTearDown(controller.dispose);

    expect(controller.captionText(DateTime(2026, 11, 29)), '29 Nov 2026');
  });
}
