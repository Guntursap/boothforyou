import 'package:boothforyou/widgets/ui/library_animated_shadow_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(WidgetTester t, Widget child) => t.pumpWidget(
    MaterialApp(
      home: Scaffold(body: Center(child: child)),
    ),
  );

  testWidgets('menampilkan label + ikon dan meneruskan tap', (t) async {
    var taps = 0;
    await pump(
      t,
      LibraryAnimatedShadowButton(
        label: 'Ekspor',
        icon: Icons.download_outlined,
        onPressed: () => taps++,
      ),
    );
    expect(find.text('Ekspor'), findsOneWidget);
    expect(find.byIcon(Icons.download_outlined), findsOneWidget);
    await t.tap(find.byType(LibraryAnimatedShadowButton));
    await t.pump();
    expect(taps, 1);
  });

  testWidgets('busy: spinner tampil, tap tidak diteruskan', (t) async {
    var taps = 0;
    await pump(
      t,
      LibraryAnimatedShadowButton(
        label: 'Ekspor',
        icon: Icons.download_outlined,
        busy: true,
        onPressed: () => taps++,
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byIcon(Icons.download_outlined), findsNothing);
    await t.tap(find.byType(LibraryAnimatedShadowButton));
    await t.pump();
    expect(taps, 0);
  });

  testWidgets('onPressed null: nonaktif, tanpa spinner', (t) async {
    await pump(
      t,
      const LibraryAnimatedShadowButton(
        label: 'Ekspor',
        icon: Icons.download_outlined,
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await t.tap(find.byType(LibraryAnimatedShadowButton));
    await t.pump();
  });
}
