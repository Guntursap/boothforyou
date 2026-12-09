import '../../core/render/photo_adjust.dart';

/// Tampilan satu slot hasil edit. Fotonya sendiri ada di `Project.photoNames`.
class SlotLook {
  static const untouched = SlotLook();

  const SlotLook({
    this.filterId = 'none',
    this.mirrored = false,
    this.adjust = const PhotoAdjust(),
  });

  final String filterId;
  final bool mirrored;
  final PhotoAdjust adjust;

  /// `[filterId, mirrored, intensity, brightness, contrast, saturation,
  /// warmth, vignette, grain]`.
  List<Object> toJson() => [
        filterId,
        mirrored,
        adjust.intensity,
        adjust.brightness,
        adjust.contrast,
        adjust.saturation,
        adjust.warmth,
        adjust.vignette,
        adjust.grain,
      ];

  /// Baris tak dikenal/kepotong jatuh ke [untouched].
  factory SlotLook.fromJson(Object? raw) {
    if (raw is! List || raw.length < 9) return untouched;
    double v(int i) => raw[i] is num ? (raw[i] as num).toDouble() : 0;
    return SlotLook(
      filterId: raw[0] is String ? raw[0] as String : 'none',
      mirrored: raw[1] == true,
      adjust: PhotoAdjust(
        intensity: v(2),
        brightness: v(3),
        contrast: v(4),
        saturation: v(5),
        warmth: v(6),
        vignette: v(7),
        grain: v(8),
      ),
    );
  }
}

/// Tampilan proyek hasil edit yang bukan foto: grading per slot, caption,
/// latar, warna tanggal. Disimpan di baris proyek (`look`) supaya tile Home
/// menampilkan hasil edit yang sama dengan editor.
class ProjectLook {
  static const empty = ProjectLook();

  const ProjectLook({
    this.slots = const [],
    this.caption,
    this.background,
    this.captionColor,
  });

  /// Tampilan per slot; slot di luar panjang list = [SlotLook.untouched].
  final List<SlotLook> slots;

  /// `null` = tanggal template, `''` = caption disembunyikan, lain = teks
  /// tulisan sendiri.
  final String? caption;

  /// `#RRGGBB` pilihan "Latar"; null = warna skin.
  final String? background;

  /// `#RRGGBB` pilihan "Warna tanggal"; null = default layout/skin.
  final String? captionColor;

  SlotLook slotAt(int i) => i < slots.length ? slots[i] : SlotLook.untouched;

  Map<String, dynamic> toJson() => {
        if (slots.isNotEmpty) 'slots': [for (final s in slots) s.toJson()],
        if (caption != null) 'caption': caption,
        if (background != null) 'background': background,
        if (captionColor != null) 'captionColor': captionColor,
      };

  factory ProjectLook.fromJson(Object? raw) {
    if (raw is! Map) return empty;
    return ProjectLook(
      slots: [
        for (final s in (raw['slots'] as List?) ?? const [])
          SlotLook.fromJson(s),
      ],
      caption: raw['caption'] is String ? raw['caption'] as String : null,
      background:
          raw['background'] is String ? raw['background'] as String : null,
      captionColor: raw['captionColor'] is String
          ? raw['captionColor'] as String
          : null,
    );
  }
}
