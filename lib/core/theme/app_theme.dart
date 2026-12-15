import 'package:material_ui/material_ui.dart';

/// Dual theme mirroring the original's Sistem/Terang/Gelap switch.
/// Dark is the historic look; light reuses the same roles.
ThemeData buildAppTheme(Brightness brightness) {
  final scheme = brightness == Brightness.dark
      ? const ColorScheme.dark(
          primary: Color(0xFFF0A35E),
          onPrimary: Color(0xFF2A1A08),
          surface: Color(0xFF101214),
          onSurface: Color(0xFFFFFFFF),
          surfaceContainer: Color(0xFF1C2023),
          surfaceContainerHighest: Color(0xFF3A2A1C),
          onSurfaceVariant: Color(0xFF9AA0A6),
          outline: Color(0xFF2A2E33),
        )
      : const ColorScheme.light(
          primary: Color(0xFFC2410C),
          onPrimary: Color(0xFFFFFFFF),
          surface: Color(0xFFF6F3EE),
          onSurface: Color(0xFF1A1718),
          surfaceContainer: Color(0xFFFFFFFF),
          surfaceContainerHighest: Color(0xFFF3E3D3),
          onSurfaceVariant: Color(0xFF6B6F76),
          outline: Color(0xFFE0DAD8),
        );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.fuchsia: FadeForwardsPageTransitionsBuilder(),
    }),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      centerTitle: false,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        minimumSize: const Size(double.infinity, 60),
        textStyle:
            TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: scheme.surfaceContainer,
      selectedColor: scheme.surfaceContainerHighest,
      labelStyle: TextStyle(color: scheme.onSurface),
      secondaryLabelStyle: TextStyle(color: scheme.onSurface),
      side: BorderSide(color: scheme.outline),
      shape: StadiumBorder(),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
  );
}
