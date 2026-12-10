import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;

import 'core/theme/app_theme.dart';
import 'features/preview/preview_screen.dart';
import 'l10n/strings.dart';

/// Locale forced in the preview; `id` is the app default and the language
/// the plain reference captures were taken in.
const kPreviewLocale = String.fromEnvironment(
  'PREVIEW_LOCALE',
  defaultValue: 'id',
);

/// Dev-only root selected with `--dart-define=PREVIEW=true`: no router, no
/// onboarding gates, straight into [PreviewScreen]. The same screen is
/// also reachable in the normal app at `/__preview`.
class PreviewApp extends StatelessWidget {
  const PreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(Brightness.dark),
      locale: const Locale(kPreviewLocale),
      supportedLocales: [for (final c in appLocales) Locale(c)],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const PreviewScreen(),
    );
  }
}
