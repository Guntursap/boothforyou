import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/preview/preview_screen.dart';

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
      home: const PreviewScreen(),
    );
  }
}
