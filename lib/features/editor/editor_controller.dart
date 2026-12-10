import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../core/catalogue/catalogue_repository.dart';
import '../../core/catalogue/models.dart';
import '../../core/render/photo_adjust.dart';
import '../../data/models/project_look.dart';

/// Tool aktif editor.
enum EditorTool { foto, layout, bingkai, filter, atur, teks }

/// Session state mesin editor: foto, layout, skin, filter, adjust,
/// caption, overrides Bingkai, tool, seleksi, undo. Tanpa BuildContext,
/// tanpa Riverpod — page yang wiring side-effect (project store, nav).
class EditorController extends ChangeNotifier {
  EditorController({
    required this.catalogue,
    required LayoutTemplate template,
    SkinDef? initialSkin,
  }) : _layout = template,
       _photos = List<File?>.filled(template.slots.length, null),
       _filters = List<String>.filled(template.slots.length, defaultFilterId),
       _adjusts = List<PhotoAdjust>.generate(
         template.slots.length,
         (_) => const PhotoAdjust(),
       ),
       _mirrored = List<bool>.filled(template.slots.length, false),
       _crops = List<SlotCrop>.filled(template.slots.length, const SlotCrop()),
       _skin = initialSkin ?? pickDefaultSkin(template, catalogue.skins);

  static const String defaultFilterId = 'none';

  final Catalogue catalogue;

  LayoutTemplate _layout;
  List<File?> _photos;
  List<String> _filters;
  List<PhotoAdjust> _adjusts;
  List<bool> _mirrored;
  List<SlotCrop> _crops;
  SkinDef _skin;
  final TextEditingController caption = TextEditingController();
  final List<List<File?>> _history = [];
  int? _selected;
  EditorTool _tool = EditorTool.foto;
  bool _busy = false;
  bool _showCaption = true;
  bool _useDate = true;
  Color? _bgOverride;
  Color? _captionColor;

  LayoutTemplate get layout => _layout;
  List<File?> get photos => _photos;
  SkinDef get skin => _skin;
  EditorTool get tool => _tool;
  int? get selected => _selected;
  bool get busy => _busy;
  bool get showCaption => _showCaption;
  bool get useDate => _useDate;
  Color? get backgroundOverride => _bgOverride;
  Color? get captionColor => _captionColor;
  bool get canUndo => _history.isNotEmpty;
  int get filledCount => _photos.where((f) => f != null).length;

  bool get hasSelection =>
      _selected != null &&
      _selected! < _photos.length &&
      _photos[_selected!] != null;

  List<LayoutTemplate> get sameCategoryTemplates => [
    for (final t in catalogue.templates)
      if (t.category == _layout.category) t,
  ];

  /// Effective caption: hidden, template date, or custom text.
  String captionText(DateTime now, {String locale = 'en'}) {
    if (!_showCaption) return '';
    if (_useDate) return _layout.caption?.resolve(now, locale: locale) ?? '';
    return caption.text;
  }

  /// Tampilan editor sekarang, siap disimpan ke baris proyek.
  ProjectLook get projectLook => ProjectLook(
        slots: [
          for (var i = 0; i < _photos.length; i++)
            SlotLook(
              filterId: _filters[i],
              mirrored: _mirrored[i],
              adjust: _adjusts[i],
            ),
        ],
        caption: !_showCaption ? '' : (_useDate ? null : caption.text),
        background: _bgOverride == null ? null : hexOf(_bgOverride!),
        captionColor: _captionColor == null ? null : hexOf(_captionColor!),
      );

  /// Membuka kembali proyek: grading per slot + caption/latar tersimpan.
  void restoreLook(ProjectLook look) {
    for (var i = 0;
        i < _layout.slots.length && i < look.slots.length;
        i++) {
      final l = look.slots[i];
      if (catalogue.filters.any((f) => f.id == l.filterId)) {
        _filters[i] = l.filterId;
      }
      _adjusts[i] = l.adjust;
      _mirrored[i] = l.mirrored;
    }
    _showCaption = look.caption != '';
    _useDate = look.caption == null;
    _bgOverride = look.background == null ? null : parseHex(look.background!);
    _captionColor =
        look.captionColor == null ? null : parseHex(look.captionColor!);
    final text = look.caption ?? '';
    caption.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    notifyListeners();
  }

  void setTool(EditorTool t) {
    _tool = t;
    notifyListeners();
  }

  void setBusy(bool b) {
    _busy = b;
    notifyListeners();
  }

  /// Slot tap: filled slots become selection, empty slots open Foto.
  void selectSlot(int i) {
    if (_photos[i] != null) {
      _selected = i;
    } else {
      _selected = null;
      _tool = EditorTool.foto;
    }
    notifyListeners();
  }

  void snapshot() {
    _history.add(List<File?>.from(_photos));
    if (_history.length > 20) _history.removeAt(0);
  }

  void undo() {
    if (_history.isEmpty) return;
    _photos = _history.removeLast();
    _selected = null;
    notifyListeners();
  }

  List<int> targets([int? only]) {
    if (only != null) return [only];
    final empty = [
      for (var i = 0; i < _photos.length; i++)
        if (_photos[i] == null) i,
    ];
    return empty.isEmpty ? List.generate(_photos.length, (i) => i) : empty;
  }

  void fill(List<int> slots, List<File> files) {
    if (files.isEmpty) return;
    snapshot();
    for (var k = 0; k < slots.length && k < files.length; k++) {
      _photos[slots[k]] = files[k];
      // New photo → its own automatic framing, not the old one's.
      _crops[slots[k]] = const SlotCrop();
    }
    notifyListeners();
  }

  /// Reopening a project: put its saved files back into their slots.
  void restorePhotos(List<File?> photos) {
    _photos = _resized<File?>(photos, _layout.slots.length, null);
    notifyListeners();
  }

  void removeAt(int i) {
    snapshot();
    _photos[i] = null;
    _crops[i] = const SlotCrop();
    _selected = null;
    notifyListeners();
  }

  /// Per-slot grading state, mirroring the original (filter + adjust +
  /// mirror per photo; "terapkan ke semua" copies the selected slot).
  String slotFilterId(int i) =>
      (i >= 0 && i < _filters.length) ? _filters[i] : defaultFilterId;

  FilterDef slotFilter(int i) {
    final id = slotFilterId(i);
    return catalogue.filters.firstWhere(
      (f) => f.id == id,
      orElse: () => catalogue.filters.first,
    );
  }

  SlotCrop slotCrop(int i) =>
      (i >= 0 && i < _crops.length) ? _crops[i] : const SlotCrop();

  List<SlotCrop> get slotCrops => List<SlotCrop>.unmodifiable(_crops);

  /// Committed pan/zoom from a canvas gesture (persisted by the page).
  void setCrop(int i, SlotCrop crop) {
    if (i < 0 || i >= _crops.length) return;
    if (_crops[i].key == crop.key) return;
    _crops[i] = crop;
    notifyListeners();
  }

  /// Framing back to the automatic cover crop.
  void resetCrop(int i) {
    if (i < 0 || i >= _crops.length) return;
    _crops[i] = const SlotCrop();
    notifyListeners();
  }

  /// Reopening a project: saved framing back into its slots.
  void restoreCrops(List<SlotCrop> crops) {
    _crops = _resized<SlotCrop>(
        crops, _layout.slots.length, const SlotCrop());
    notifyListeners();
  }

  PhotoAdjust slotAdjust(int i) =>
      (i >= 0 && i < _adjusts.length) ? _adjusts[i] : const PhotoAdjust();

  bool slotMirrored(int i) =>
      (i >= 0 && i < _mirrored.length) ? _mirrored[i] : false;

  List<T> _resized<T>(List<T> src, int n, T fill) =>
      List<T>.generate(n, (i) => i < src.length ? src[i] : fill);

  void pickLayout(LayoutTemplate t) {
    if (t.id == _layout.id) return;
    snapshot();
    final kept = _photos;
    _layout = t;
    _photos = List<File?>.generate(
      t.slots.length,
      (i) => i < kept.length ? kept[i] : null,
    );
    _filters = _resized(_filters, t.slots.length, defaultFilterId);
    _adjusts = _resized(_adjusts, t.slots.length, const PhotoAdjust());
    _mirrored = _resized(_mirrored, t.slots.length, false);
    _selected = null;
    _useDate = true;
    caption.clear();
    notifyListeners();
  }

  void pickSkin(SkinDef s) {
    _skin = s;
    notifyListeners();
  }

  void pickFilter(FilterDef f, {bool all = false}) {
    final ids = all
        ? List<int>.generate(_filters.length, (i) => i)
        : [if (_selected != null && _photos[_selected!] != null) _selected!];
    for (final i in ids) {
      _filters[i] = f.id;
      _adjusts[i] = PhotoAdjust(intensity: f.defaultIntensity);
    }
    notifyListeners();
  }

  void setAdjust(PhotoAdjust a, {bool all = false}) {
    final ids = all
        ? List<int>.generate(_adjusts.length, (i) => i)
        : [if (_selected != null && _photos[_selected!] != null) _selected!];
    for (final i in ids) {
      _adjusts[i] = a;
    }
    notifyListeners();
  }

  void resetAdjust({bool all = false}) {
    final ids = all
        ? List<int>.generate(_adjusts.length, (i) => i)
        : [if (_selected != null && _photos[_selected!] != null) _selected!];
    for (final i in ids) {
      _adjusts[i] = PhotoAdjust(intensity: slotFilter(i).defaultIntensity);
    }
    notifyListeners();
  }

  void toggleMirror() {
    final s = _selected;
    if (s == null || _photos[s] == null) return;
    _mirrored[s] = !_mirrored[s];
    notifyListeners();
  }

  void clearSelection() {
    _selected = null;
    notifyListeners();
  }

  void setShowCaption(bool v) {
    _showCaption = v;
    notifyListeners();
  }

  void setUseDate(bool v) {
    _useDate = v;
    notifyListeners();
  }

  void onCaptionChanged() {
    if (caption.text.isNotEmpty) _useDate = false;
    notifyListeners();
  }

  /// "Latar" palette app original selain chip pertama, dibaca per-chip dari
  /// capture panel Bingkai (`ref_colour_panel/README.md`). Chip pertama =
  /// warna skin aktif ([bgFirst]).
  static const bgPalette = [
    Color(0xFFFFD666),
    Color(0xFFFF9F43),
    Color(0xFFFF8FB8),
    Color(0xFFE63E7A),
    Color(0xFFB794F6),
    Color(0xFF7FB4F0),
    Color(0xFF7ED9C4),
    Color(0xFF9BE15D),
    Color(0xFFC8102E),
    Color(0xFF6E3C1E),
    Color(0xFF1F6B52),
    Color(0xFF1E3AA0),
    Color(0xFF3B1F6E),
    Color(0xFF1E1433),
    Color(0xFF2A2526),
    Color(0xFF0E0C0D),
    Color(0xFFFFFFFF),
    Color(0xFFFDFBF9),
    Color(0xFFF4EBDD),
    Color(0xFFF6E8EC),
    Color(0xFFE7F0F4),
    Color(0xFFDCEFE8),
    Color(0xFFF2ECD9),
  ];

  /// "Warna tanggal" palette selain chip pertama (skin accent).
  static const datePalette = [
    Color(0xFF1A1718),
    Color(0xFFF2ECEA),
    Color(0xFFB3232F),
    Color(0xFFC2415C),
    Color(0xFFD98324),
    Color(0xFF256B57),
    Color(0xFF2F5D8C),
    Color(0xFF6B4A8F),
    Color(0xFFF0D68A),
  ];

  /// Swatch pertama = warna skin aktif. Original menampilkannya untuk semua
  /// skin (dots `#FFF3E2`, `ugly_sweater` `#B3202C`).
  Color get bgFirst => _skin.background;

  List<Color> get bgOptions =>
      [bgFirst, ...bgPalette.where((c) => c != bgFirst)];

  Color? get bgSelected => _bgOverride ?? bgFirst;

  void toggleBackground(Color c) {
    final sb = _skin.background;
    _bgOverride = (c == sb || c == _bgOverride) ? null : c;
    notifyListeners();
  }

  Color? get dateDefault {
    final cap = _layout.caption;
    return cap == null
        ? null
        : (cap.useAccent ? _skin.accent : const Color(0xFF1A1718));
  }

  /// Chip pertama baris tanggal = accent skin aktif (capture original).
  List<Color> get dateOptions =>
      [_skin.accent, ...datePalette.where((c) => c != _skin.accent)];

  void toggleCaptionColor(Color c) {
    final d = dateDefault;
    _captionColor = (c == d || c == _captionColor) ? null : c;
    notifyListeners();
  }

  @override
  void dispose() {
    caption.dispose();
    super.dispose();
  }
}
