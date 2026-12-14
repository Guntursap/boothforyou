import 'package:boothforyou/core/theme/app_theme.dart';
import 'package:boothforyou/features/editor/widgets/editor_app_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(WidgetTester t, {required VoidCallback onRename}) =>
      t.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(Brightness.dark),
          locale: const Locale('id'),
          supportedLocales: const [Locale('id')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(
            appBar: EditorAppBar(
              projectName: 'Proyek A',
              subtitle: 'Strip 4 · 2/4',
              canUndo: true,
              busy: false,
              onBack: () {},
              onRename: onRename,
              onUndo: () {},
              onExport: () {},
            ),
          ),
        ),
      );

  testWidgets('pensil punya target sentuh >= 32 px dan memicu rename',
      (t) async {
    var renames = 0;
    await pump(t, onRename: () => renames++);

    final pencil = find.ancestor(
      of: find.byIcon(Icons.edit_outlined),
      matching: find.byType(IconButton),
    );
    expect(pencil, findsOneWidget);
    final size = t.getSize(pencil);
    expect(size.width, greaterThanOrEqualTo(32));
    expect(size.height, greaterThanOrEqualTo(32));

    await t.tap(pencil);
    await t.pump();
    expect(renames, 1);
  });
}
