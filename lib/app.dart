import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/providers/app_providers.dart';
import 'l10n/strings.dart';

/// Dark-only app shell on GoRouter. Locale follows the stored language.
class BoothForYouApp extends ConsumerWidget {
  const BoothForYouApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Sync sekali per start; listen (bukan watch) supaya tidak rebuild.
    ref.listen(skinSyncProvider, (_, _) {});
    // Poll konfigurasi Mode Spesial dari API (realtime).
    ref.listen(specialSyncProvider, (_, _) {});
    final router = ref.watch(routerProvider);
    final code = ref.watch(localeCodeProvider);
    final mode = ref.watch(themeModeProvider);
    return MaterialApp.router(
      title: 'BoothForYou',
      // The DEBUG ribbon covers the canvas corner the parity captures
      // compare against.
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      themeMode: switch (mode) {
        'light' => ThemeMode.light,
        'system' => ThemeMode.system,
        _ => ThemeMode.dark,
      },
      locale: Locale(code),
      supportedLocales: [for (final c in appLocales) Locale(c)],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
    );
  }
}
