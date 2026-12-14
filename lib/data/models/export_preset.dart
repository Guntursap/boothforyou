/// Export presets mirroring the original `export_preset.dart` surface:
/// Format bawaan (JPG/PNG/WEBP) + Ukuran bawaan (Medsos/Resolusi/Cetak/
/// Story/Hemat data). Pixel targets are best-effort reconstructions:
/// Medsos is a capped shareable file, full is native x2, prints target
/// 300dpi long edges.
class ExportPreset {
  final String id;
  final int longEdge;

  const ExportPreset._(this.id, this.longEdge);

  static const medsos = ExportPreset._('medsos', 1440);
  static const full = ExportPreset._('full', 0);
  static const stripPrint = ExportPreset._('strip', 1800);
  static const photoPrint = ExportPreset._('photo', 1800);
  static const story = ExportPreset._('story', 1920);
  static const light = ExportPreset._('light', 1080);

  static ExportPreset resolve(String sizeId) => switch (sizeId) {
        'full' => full,
        'strip' => stripPrint,
        'photo' => photoPrint,
        'story' => story,
        'light' => light,
        _ => medsos,
      };

  /// Effective longest edge for [canvasLongest]. 0 means native x2.
  int edgeFor(int canvasLongest) =>
      longEdge <= 0 ? (canvasLongest * 2).round() : longEdge;
}
