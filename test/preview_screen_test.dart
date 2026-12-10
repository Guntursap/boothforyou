import 'package:boothforyou/core/catalogue/catalogue_repository.dart';
import 'package:boothforyou/data/providers/app_providers.dart';
import 'package:boothforyou/features/preview/preview_screen.dart';
import 'package:boothforyou/widgets/template_canvas.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The parity preview must show one layout, one skin, and the canvas'
/// empty-slot chrome — that is what a capture is compared against.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Catalogue bundled;
  setUpAll(() async => bundled = await loadCatalogue());

  Future<void> pumpPreview(WidgetTester t, Catalogue cat) async {
    await t.pumpWidget(
      ProviderScope(
        overrides: [catalogueProvider.overrideWith((ref) => cat)],
        child: const MaterialApp(home: PreviewScreen()),
      ),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
  }

  testWidgets('preview pins polaroid_1 to happy_thanksgiving', (t) async {
    await pumpPreview(t, bundled);

    final canvas = t.widget<TemplateCanvas>(find.byType(TemplateCanvas));
    expect(canvas.layout.id, 'polaroid_1');
    expect(canvas.skin.id, 'happy_thanksgiving');
    // Empty slots keep their skin frame and plus: the reference capture is
    // the "no photos yet" state.
    expect(canvas.hideChrome, isFalse);
  });

  testWidgets('unknown layout reports instead of throwing', (t) async {
    await pumpPreview(
      t,
      const Catalogue(
        templates: [],
        skins: [],
        filters: [],
        events: [],
        aliases: {},
      ),
    );

    expect(find.textContaining('unknown layout'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
