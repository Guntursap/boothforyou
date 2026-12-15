import 'package:material_ui/material_ui.dart';

Color parseHex(String? hex, [Color fallback = Colors.white]) {
  if (hex == null || hex.isEmpty) return fallback;
  var h = hex.replaceAll('#', '');
  if (h.length == 6) h = 'FF$h';
  if (h.length != 8) return fallback;
  return Color(int.tryParse(h, radix: 16) ?? 0xFFFFFFFF);
}

/// `#RRGGBB` (alpha dibuang) — pasangan [parseHex] untuk menyimpan
/// pilihan warna di baris proyek.
String hexOf(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

 class SlotRect {
   final double x, y, w, h;
   final double cornerRadius;
   /// Clockwise degrees (Play parity: tilt layouts rotate slots).
   final double rotation;
   const SlotRect(this.x, this.y, this.w, this.h,
       [this.cornerRadius = 0, this.rotation = 0]);
   factory SlotRect.fromJson(Map<String, dynamic> j) => SlotRect(
         (j['x'] as num).toDouble(),
         (j['y'] as num).toDouble(),
         (j['width'] as num).toDouble(),
         (j['height'] as num).toDouble(),
         (j['cornerRadius'] as num?)?.toDouble() ?? 0,
         (j['rotation'] as num?)?.toDouble() ?? 0,
       );

  /// Rounded rect for this slot at display scale; a radius at least half
  /// the shortest edge collapses to a circle/ellipse.
  ///
  /// Default factor 0.09 (was 0.045): the original app's slot corners
  /// are much rounder than 4.5% of the width — Story Frame measures
  /// ~62 design px radius on a ~908px-wide slot (~6.8%), Polaroid
  /// ~60px, while 0.045 rendered only ~30px. (Grid Pair's original
  /// radius is smaller, ~30px; it will read slightly rounder until
  /// that layout gets its own pass.)
  Radius displayRadius(double s) {
    final r = cornerRadius > 0 ? cornerRadius * s : w * 0.09 * s;
    return Radius.circular(r);
  }

}

class CaptionDef {
  final double x, y, w, h;
  final String defaultText;
  final double fontSize;
  final bool uppercase;
  final String align;
  final bool useAccent;
  final double letterSpacing;
  const CaptionDef({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.defaultText,
    required this.fontSize,
    required this.uppercase,
    required this.align,
    required this.useAccent,
    this.letterSpacing = 0,
  });
  factory CaptionDef.fromJson(Map<String, dynamic> j) => CaptionDef(
        x: (j['x'] as num).toDouble(),
        y: (j['y'] as num).toDouble(),
        w: (j['width'] as num).toDouble(),
        h: (j['height'] as num).toDouble(),
        defaultText: j['defaultText'] as String? ?? '',
        fontSize: (j['fontSize'] as num?)?.toDouble() ?? 26,
        uppercase: j['uppercase'] as bool? ?? false,
        align: j['align'] as String? ?? 'center',
        useAccent: j['useAccent'] as bool? ?? false,
        letterSpacing: (j['letterSpacing'] as num?)?.toDouble() ?? 0,
      );

  /// Title case: [uppercase] decides the final casing. Hard-coded caps
  /// made `uppercase: false` layouts (the polaroid family) read
  /// "29 NOV 2026" while the original shows "29 Nov 2026".
  ///
  /// One row per app locale; a locale without a row falls back to `en`.
  /// Only `id` is measured against the original captures — the other rows
  /// are the language's usual short month names.
  static const _months = <String, List<String>>{
    'id': ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
           'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'],
    'en': ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
           'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'],
    'ar': ['ينا', 'فبر', 'مار', 'أبر', 'ماي', 'يون',
           'يول', 'أغس', 'سبت', 'أكت', 'نوف', 'ديس'],
    'de': ['Jan', 'Feb', 'Mär', 'Apr', 'Mai', 'Jun',
           'Jul', 'Aug', 'Sep', 'Okt', 'Nov', 'Dez'],
    'es': ['Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun',
           'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'],
    'fr': ['Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Juin',
           'Juil', 'Août', 'Sep', 'Oct', 'Nov', 'Déc'],
    'hi': ['जन', 'फ़र', 'मार्च', 'अप्रै', 'मई', 'जून',
           'जुल', 'अग', 'सित', 'अक्टू', 'नव', 'दिस'],
    'ja': ['1月', '2月', '3月', '4月', '5月', '6月',
           '7月', '8月', '9月', '10月', '11月', '12月'],
    'ko': ['1월', '2월', '3월', '4월', '5월', '6월',
           '7월', '8월', '9월', '10월', '11월', '12월'],
    'pt': ['Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun',
           'Jul', 'Ago', 'Set', 'Out', 'Nov', 'Dez'],
    'ru': ['Янв', 'Фев', 'Мар', 'Апр', 'Май', 'Июн',
           'Июл', 'Авг', 'Сен', 'Окт', 'Ноя', 'Дек'],
    'th': ['ม.ค.', 'ก.พ.', 'มี.ค.', 'เม.ย.', 'พ.ค.', 'มิ.ย.',
           'ก.ค.', 'ส.ค.', 'ก.ย.', 'ต.ค.', 'พ.ย.', 'ธ.ค.'],
    'tr': ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
           'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'],
    'vi': ['Th1', 'Th2', 'Th3', 'Th4', 'Th5', 'Th6',
           'Th7', 'Th8', 'Th9', 'Th10', 'Th11', 'Th12'],
    'zh': ['1月', '2月', '3月', '4月', '5月', '6月',
           '7月', '8月', '9月', '10月', '11月', '12月'],
  };

  /// "{date}" renders like the original: "27 Nov 2026" / "27 NOV 2026",
  /// with the month abbreviation of [locale] (app locale; `en` fallback).
  /// The day carries no leading zero: the original shows "1 DES 2026".
  String resolve(DateTime now, {String locale = 'en'}) {
    final code = locale.split(RegExp(r'[-_]')).first.toLowerCase();
    final months = _months[code] ?? _months['en']!;
    final d = '${now.day} ${months[now.month - 1]} ${now.year}';
    var s = defaultText.replaceAll('{date}', d);
    return uppercase ? s.toUpperCase() : s;
  }
}

class LayoutTemplate {
  final String id, name, category;
  final bool isPro;
  final double canvasW, canvasH;
  final String background, accent;
  /// Slot rects of the plain skin (`assets/templates/templates.json`
  /// `slots`). Plain is the patokan: every skin without a window band
  /// draws these rects unchanged.
  final List<SlotRect> slots;

  /// Slot rects the themed skins draw (JSON `themeSlots`), measured from
  /// the original app. Themes lay the group out into their header/footer
  /// body, so this is authored separately instead of derived: measured on
  /// the plain captures the two differ by up to 200 design units and no
  /// single transform reproduces one from the other. Null means the
  /// layout has no themed variant and `slots` is used for every skin.
  final List<SlotRect>? themeSlots;

  final List<Map<String, dynamic>> layers;
  final CaptionDef? caption;

  /// Slot stiker layout ini (JSON `stickerSlots`), dipakai SEMUA skin
  /// berstiker di layout ini: slot ke-i menggambar payload `items` skin itu
  /// secara bergilir. Kosong = jalur lama (anchor + jitter acak).
  final List<Map<String, dynamic>> stickerSlots;

  /// Ruang di puncak kanvas yang disediakan untuk pill caption (unit design,
  /// JSON `captionSpace`). Skin tema menarik artwork band header turun
  /// sebesar ini supaya pill tanggal di layout caption-atas tidak menimpa
  /// banner/script header skin. 0 = perilaku lama.
  final double captionSpace;

  const LayoutTemplate({
    required this.id,
    required this.name,
    required this.category,
    required this.isPro,
    required this.canvasW,
    required this.canvasH,
    required this.background,
    required this.accent,
    required this.slots,
    required this.layers,
    required this.caption,
    this.themeSlots,
    this.stickerSlots = const [],
    this.captionSpace = 0,
  });
  factory LayoutTemplate.fromJson(Map<String, dynamic> j) => LayoutTemplate(
        id: j['id'] as String,
        name: j['name'] as String? ?? (j['id'] as String),
        category: j['category'] as String? ?? 'strip',
        isPro: j['isPro'] as bool? ?? false,
        canvasW: ((j['canvas'] as Map)['width'] as num).toDouble(),
        canvasH: ((j['canvas'] as Map)['height'] as num).toDouble(),
        background: j['background'] as String? ?? '#FFFFFF',
        accent: j['accent'] as String? ?? '#1A1718',
        slots: ((j['slots'] as List?) ?? const [])
            .map((e) => SlotRect.fromJson(e as Map<String, dynamic>))
            .toList(),
        themeSlots: j['themeSlots'] is List
            ? (j['themeSlots'] as List)
                  .map((e) => SlotRect.fromJson(e as Map<String, dynamic>))
                  .toList()
            : null,
        layers: ((j['layers'] as List?) ?? const [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList(),
        stickerSlots: ((j['stickerSlots'] as List?) ?? const [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList(),
        caption: j['caption'] == null
            ? null
            : CaptionDef.fromJson(j['caption'] as Map<String, dynamic>),
        captionSpace: (j['captionSpace'] as num?)?.toDouble() ?? 0,
      );
}

class SkinDef {
  final String id, name, theme;
  final bool isPro;
  final bool isNew;

  /// Skin hasil unduhan API (`SKINS_API_BASE`), bukan bundled. Dipasang
  /// `loadCatalogue`, bukan JSON, supaya penanda tetap benar walau API
  /// tidak mengirim flag apa pun.
  final bool isRemote;
  final Map<String, dynamic> raw;
  const SkinDef({
    required this.id,
    required this.name,
    required this.theme,
    required this.isPro,
    this.isNew = false,
    this.isRemote = false,
    required this.raw,
  });
  factory SkinDef.fromJson(Map<String, dynamic> j) => SkinDef(
        id: j['id'] as String,
        name: j['name'] as String? ?? (j['id'] as String),
        theme: j['theme'] as String? ?? 'basic',
        isPro: j['isPro'] as bool? ?? false,
        isNew: j['isNew'] as bool? ?? false,
        raw: j,
      );
  Color get background => parseHex(raw['background'] as String?);
  Color get accent =>
      parseHex(raw['accent'] as String?, const Color(0xFF1A1718));
}

class FilterDef {
  final String id, name;
  final bool isPro;
  final String? lut;
  final double defaultIntensity;
  FilterDef(
      {required this.id,
      required this.name,
      required this.isPro,
      required this.lut,
      this.defaultIntensity = 1.0});
  factory FilterDef.fromJson(Map<String, dynamic> j) => FilterDef(
        id: j['id'] as String,
        name: j['name'] as String? ?? (j['id'] as String),
        isPro: j['isPro'] as bool? ?? false,
        lut: j['lut'] as String?,
        defaultIntensity:
            (j['defaultIntensity'] as num?)?.toDouble() ?? 1.0,
      );
}

String _pick(Map<String, dynamic>? m, String lang) {
  if (m == null || m.isEmpty) return '';
  return (m[lang] ?? m['en'] ?? m.values.first ?? '').toString();
}

class BoothEvent {
  final String id, season, category, hero;
  final DateTime start, end;
  final Map<String, dynamic> title, subtitle, body;
  const BoothEvent({
    required this.id,
    required this.season,
    required this.category,
    required this.hero,
    required this.start,
    required this.end,
    required this.title,
    required this.subtitle,
    required this.body,
  });
  factory BoothEvent.fromJson(Map<String, dynamic> j) => BoothEvent(
        id: j['id'] as String,
        season: j['season'] as String? ?? '',
        category: j['category'] as String? ?? '',
        hero: j['hero'] as String? ?? '',
        start: DateTime.parse(j['start'] as String),
        end: DateTime.parse(j['end'] as String),
        title: Map<String, dynamic>.from(j['title'] as Map? ?? const {}),
        subtitle: Map<String, dynamic>.from(j['subtitle'] as Map? ?? const {}),
        body: Map<String, dynamic>.from(j['body'] as Map? ?? const {}),
      );
  bool activeAt(DateTime now) =>
      !now.isBefore(start) && !now.isAfter(end.add(const Duration(days: 1)));
  String titleIn(String lang) => _pick(title, lang);
  String subtitleIn(String lang) => _pick(subtitle, lang);
  String bodyIn(String lang) => _pick(body, lang);
}
