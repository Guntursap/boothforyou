/// Layout tokens. Colors live in the ThemeData color schemes
/// (see app_theme.dart) so the light theme works everywhere.
abstract final class AppTokens {
  static const radiusCard = 16.0;
  static const pad = 20.0;

  static const fontTitle = 26.0;
  static const fontSection = 16.0;
  static const fontBody = 15.0;
  static const fontMeta = 13.0;
  static const fontMicro = 12.0;
  static const gapS = 4.0;
  static const gap = 8.0;
  static const gapL = 16.0;
  static const motionFast = Duration(milliseconds: 120);
  static const motionBase = Duration(milliseconds: 200);
  static const motionSlow = Duration(milliseconds: 320);
}
