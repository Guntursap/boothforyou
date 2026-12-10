import 'package:material_ui/material_ui.dart';

import '../../../../core/render/photo_adjust.dart';

/// One Atur tool: icon, localized label key, and its value accessors.
class AdjustTool {
  final IconData icon;
  final String labelKey;
  final double Function(PhotoAdjust adjust) read;
  final PhotoAdjust Function(PhotoAdjust adjust, double value) write;

  const AdjustTool({
    required this.icon,
    required this.labelKey,
    required this.read,
    required this.write,
  });
}

/// Tool order mirrors the original panel.
const List<AdjustTool> adjustTools = [
  AdjustTool(
    icon: Icons.brightness_6_outlined,
    labelKey: 'brightness',
    read: _brightness,
    write: _withBrightness,
  ),
  AdjustTool(
    icon: Icons.contrast_outlined,
    labelKey: 'contrast',
    read: _contrast,
    write: _withContrast,
  ),
  AdjustTool(
    icon: Icons.palette_outlined,
    labelKey: 'saturation',
    read: _saturation,
    write: _withSaturation,
  ),
  AdjustTool(
    icon: Icons.thermostat_outlined,
    labelKey: 'warmth',
    read: _warmth,
    write: _withWarmth,
  ),
  AdjustTool(
    icon: Icons.vignette_outlined,
    labelKey: 'vignette',
    read: _vignette,
    write: _withVignette,
  ),
  AdjustTool(
    icon: Icons.grain_outlined,
    labelKey: 'grain',
    read: _grain,
    write: _withGrain,
  ),
];

double _brightness(PhotoAdjust a) => a.brightness;
double _contrast(PhotoAdjust a) => a.contrast;
double _saturation(PhotoAdjust a) => a.saturation;
double _warmth(PhotoAdjust a) => a.warmth;
double _vignette(PhotoAdjust a) => a.vignette;
double _grain(PhotoAdjust a) => a.grain;

PhotoAdjust _withBrightness(PhotoAdjust a, double v) =>
    a.copyWith(brightness: v);
PhotoAdjust _withContrast(PhotoAdjust a, double v) => a.copyWith(contrast: v);
PhotoAdjust _withSaturation(PhotoAdjust a, double v) =>
    a.copyWith(saturation: v);
PhotoAdjust _withWarmth(PhotoAdjust a, double v) => a.copyWith(warmth: v);
PhotoAdjust _withVignette(PhotoAdjust a, double v) => a.copyWith(vignette: v);
PhotoAdjust _withGrain(PhotoAdjust a, double v) => a.copyWith(grain: v);
