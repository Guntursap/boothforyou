import '../../core/catalogue/models.dart';

/// Manual color grading deltas feeding `lut_filter.frag` uniforms.
/// All -1..1 except [intensity] (0..1 LUT mix). Filters only carry
/// `defaultIntensity`; the rest is user-driven via Atur, defaulting to 0.
class PhotoAdjust {
  final double brightness;
  final double contrast;
  final double saturation;
  final double warmth;
  final double vignette;
  final double grain;
  final double intensity;

  const PhotoAdjust({
    this.brightness = 0,
    this.contrast = 0,
    this.saturation = 0,
    this.warmth = 0,
    this.vignette = 0,
    this.grain = 0,
    this.intensity = 1,
  });

  PhotoAdjust copyWith({
    double? brightness,
    double? contrast,
    double? saturation,
    double? warmth,
    double? vignette,
    double? grain,
    double? intensity,
  }) =>
      PhotoAdjust(
        brightness: brightness ?? this.brightness,
        contrast: contrast ?? this.contrast,
        saturation: saturation ?? this.saturation,
        warmth: warmth ?? this.warmth,
        vignette: vignette ?? this.vignette,
        grain: grain ?? this.grain,
        intensity: intensity ?? this.intensity,
      );

  /// Uniforms 4..11 of lut_filter.frag in declaration order.
  List<double> get uniforms => [
        intensity.clamp(0.0, 1.0),
        brightness,
        contrast,
        saturation,
        warmth,
        vignette,
        grain,
        0, // uSeed: static grain field is fine without animation
      ];
}

/// Per-slot pan/zoom inside the cover crop. [scale] >= 1 zooms in;
/// [dx]/[dy] shift the window center in cover-rect fractions, clamped.
class SlotCrop {
  final double scale;
  final double dx;
  final double dy;

  const SlotCrop({this.scale = 1, this.dx = 0, this.dy = 0});

  String get key =>
      '${scale.toStringAsFixed(2)}|${dx.toStringAsFixed(2)}|${dy.toStringAsFixed(2)}';

  /// `key` round-trips through the project file (see [decode]).
  static SlotCrop decode(String raw) {
    final p = raw.split('|');
    if (p.length != 3) return const SlotCrop();
    double v(int i) => double.tryParse(p[i]) ?? 0;
    return SlotCrop(scale: v(0), dx: v(1), dy: v(2));
  }
}

/// Picks the default skin for a template, mirroring `theme_fit.dart`:
/// prefer a skin whose theme matches the template category, else plain.
SkinDef pickDefaultSkin(
    LayoutTemplate template, List<SkinDef> skins) {
  SkinDef? plain;
  for (final s in skins) {
    if (s.id == 'plain') plain ??= s;
    if (s.theme == template.category) return s;
  }
  return plain ?? skins.first;
}
