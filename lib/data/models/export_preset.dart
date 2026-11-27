/// Export presets mirroring the original `export_preset.dart` surface:
/// Format bawaan (JPG/PNG) + Ukuran bawaan (Medsos/Resolusi/Cetak).
/// Pixel targets are best-effort reconstructions: Medsos is a capped
/// shareable file, full is native x2, prints target 300dpi long edges.
class ExportPreset {
  final String id;
  final bool jpg;
  final int longEdge;

  const ExportPreset._(this.id, this.jpg, this.longEdge);

  static const medsos = ExportPreset._('medsos', true, 1440);
  static const full = ExportPreset._('full', false, 0);
  static const stripPrint = ExportPreset._('strip', false, 1800);
  static const photoPrint = ExportPreset._('photo', false, 1800);

  static ExportPreset resolve(String sizeId) => switch (sizeId) {
        'full' => full,
        'strip' => stripPrint,
        'photo' => photoPrint,
        _ => medsos,
      };

  /// Effective longest edge for [canvasLongest]. 0 means native x2.
  int edgeFor(int canvasLongest) =>
      longEdge <= 0 ? (canvasLongest * 2).round() : longEdge;
}
