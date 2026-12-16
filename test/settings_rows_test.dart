import 'package:boothforyou/core/env/app_env.dart';
import 'package:boothforyou/core/theme/app_theme.dart';
import 'package:boothforyou/data/providers/app_providers.dart';
import 'package:boothforyou/features/settings/settings_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Settings hanya boleh memuat baris yang disetujui: tanpa "Beri nilai",
/// tanpa kebijakan privasi, tanpa ketentuan penggunaan.
void main() {
  testWidgets('baris About yang tersisa', (t) async {
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          envProvider.overrideWithValue(const AppEnv(
            sentryDsn: '',
            sentryTracesRate: 0,
            debugOverlay: false,
          )),
        ],
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          locale: const Locale('id'),
          supportedLocales: const [Locale('id')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const SettingsScreen(),
        ),
      ),
    );
    await t.pump();

    expect(find.text('Beri nilai'), findsNothing);
    expect(find.text('Kebijakan privasi'), findsNothing);
    expect(find.text('Ketentuan penggunaan'), findsNothing);

    expect(find.text('Bagikan aplikasi'), findsOneWidget);
    expect(find.text('Versi'), findsOneWidget);
    expect(find.text('Tentang'), findsOneWidget);
  });
}
