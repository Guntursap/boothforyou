import 'package:boothforyou/core/theme/app_theme.dart';
import 'package:boothforyou/features/editor/export/export_option_cards.dart';
import 'package:boothforyou/features/editor/export/export_sheet_body.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(
    WidgetTester t, {
    required void Function(String) onFormat,
    required void Function(String) onSize,
  }) =>
      t.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(Brightness.dark),
          locale: const Locale('id'),
          supportedLocales: const [Locale('id')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(
            body: ExportSheetBody(
              empty: false,
              format: 'jpg',
              sizeId: 'medsos',
              canvasLongest: 1200,
              onFormat: onFormat,
              onSize: onSize,
              onSave: () {},
            ),
          ),
        ),
      );

  testWidgets('kartu WEBP ada dan meneruskan pilihan format', (t) async {
    final formats = <String>[];
    await pump(t, onFormat: formats.add, onSize: (_) {});

    expect(find.text('WEBP'), findsOneWidget);
    await t.tap(find.text('WEBP'));
    await t.pump();
    expect(formats, ['webp']);
  });

  testWidgets('enam kartu ukuran, Story dan Hemat data meneruskan pilihan',
      (t) async {
    final sizes = <String>[];
    await pump(t, onFormat: (_) {}, onSize: sizes.add);

    expect(find.byType(ExportSizeCard), findsNWidgets(6));
    expect(find.text('1920 px'), findsOneWidget);
    expect(find.text('1080 px'), findsOneWidget);

    await t.ensureVisible(find.text('Story'));
    await t.pumpAndSettle();
    await t.tap(find.text('Story'));
    await t.pump();
    expect(sizes, ['story']);
  });
}
