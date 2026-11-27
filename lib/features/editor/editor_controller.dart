import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/catalogue/catalogue_repository.dart';
import '../../core/catalogue/models.dart';
import '../../core/render/photo_adjust.dart';

/// Tool aktif editor.
enum EditorTool { foto, layout, bingkai, filter, atur, teks }

/// Session state mesin editor: foto, layout, skin, filter, adjust,
/// caption, overrides Bingkai, tool, seleksi, undo. Tanpa BuildContext,
/// tanpa Riverpod — page yang wiring side-effect (project store, nav).
class EditorController extends ChangeNotifier {
  EditorController(
      {required this.catalogue,
      required LayoutTemplate template})
      : _layout = template,
        _photos = List<File?>.filled(template.slots.length, null),
        _skin = pickDefaultSkin(template, catalogue.skins),
        _filter = catalogue.filters.first,
        _adjust = PhotoAdjust(
            intensity:
                catalogue.filters.first.defaultIntensity);

  final Catalogue catalogue;

  LayoutTemplate _layout;
  List<File?> _photos;
  SkinDef _skin;
  FilterDef _filter;
  PhotoAdjust _adjust;
  final TextEditingController caption = TextEditingController();
  final List<List<File?>> _history = [];
  int? _selected;
  EditorTool _tool = EditorTool.foto;
  bool _busy = false;

  /// Teks panel state: show/hide caption dan date-vs-custom source.
  bool _showCaption = true;
  bool _useDate = true;

  /// Bingkai overrides, session-only seperti panel original.
  Color? _bgOverride;
  Color? _captionColor;

  LayoutTemplate get layout => _layout;
  List<File?> get photos => _photos;
  SkinDef get skin => _skin;
  FilterDef get filter => _filter;
  PhotoAdjust get adjust => _adjust;
  EditorTool get tool => _tool;
  int? get selected => _selected;
  bool get busy => _busy;
  bool get showCaption => _showCaption;
  bool get useDate => _useDate;
  Color? get backgroundOverride => _bgOverride;
  Color? get captionColor => _captionColor;
  bool get canUndo => _history.isNotEmpty;
  int get filledCount =>
      _photos.where((f) => f != null).length;

  bool get hasSelection =>
      _selected != null &&
      _selected! < _photos.length &&
      _photos[_selected!] != null;

  List<LayoutTemplate> get sameCategoryTemplates => [
        for (final t in catalogue.templates)
          if (t.category == _layout.category) t
      ];

  /// Effective caption: hidden, template date, or custom text.
  String captionText(DateTime now) {
    if (!_showCaption) return '';
    if (_useDate) return _layout.caption?.resolve(now) ?? '';
    return caption.text;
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
        if (_photos[i] == null) i
    ];
    return empty.isEmpty
        ? List.generate(_photos.length, (i) => i)
        : empty;
  }

  void fill(List<int> slots, List<File> files) {
    if (files.isEmpty) return;
    snapshot();
    for (var k = 0; k < slots.length && k < files.length; k++) {
      _photos[slots[k]] = files[k];
    }
    notifyListeners();
  }

  void removeAt(int i) {
    snapshot();
    _photos[i] = null;
    _selected = null;
    notifyListeners();
  }

  void pickLayout(LayoutTemplate t) {
    if (t.id == _layout.id) return;
    snapshot();
    final kept = _photos;
    _layout = t;
    _photos = List<File?>.generate(
        t.slots.length, (i) => i < kept.length ? kept[i] : null);
    _selected = null;
    _useDate = true;
    caption.clear();
    notifyListeners();
  }

  void pickSkin(SkinDef s) {
    _skin = s;
    notifyListeners();
  }

  void pickFilter(FilterDef f) {
    _filter = f;
    _adjust = PhotoAdjust(intensity: f.defaultIntensity);
    notifyListeners();
  }

  void setAdjust(PhotoAdjust a) {
    _adjust = a;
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

  static const bgPalette = [
    Color(0xFFF6C453),
    Color(0xFFF5A623),
    Color(0xFFF49AC1),
    Color(0xFFE53888),
    Color(0xFF9B7EDE),
    Color(0xFF7FB2E5),
    Color(0xFF7FD8B6),
  ];

  static const datePalette = [
    Colors.black,
    Colors.white,
    Color(0xFFC62828),
    Color(0xFFD81B60),
    Color(0xFFF5A623),
    Color(0xFF2E7D5B),
    Color(0xFF3568D4),
  ];

  /// First swatch mirrors the template default: the skin background
  /// (only when colored, like the original).
  Color? get _bgFirst {
    final bg = _skin.background;
    return bg.computeLuminance() < 0.85 && !bgPalette.contains(bg)
        ? bg
        : null;
  }

  List<Color> get bgOptions {
    final f = _bgFirst;
    return f == null ? bgPalette : [f, ...bgPalette];
  }

  Color? get bgSelected => _bgOverride ?? _bgFirst;

  void toggleBackground(Color c) {
    final sb = _skin.background;
    _bgOverride =
        (c == sb || c == _bgOverride) ? null : c;
    notifyListeners();
  }

  Color? get dateDefault {
    final cap = _layout.caption;
    return cap == null
        ? null
        : (cap.useAccent ? _skin.accent : Colors.black87);
  }

  List<Color> get dateOptions {
    final d = dateDefault;
    return d != null && !datePalette.contains(d)
        ? [d, ...datePalette]
        : datePalette;
  }

  void toggleCaptionColor(Color c) {
    final d = dateDefault;
    _captionColor =
        (c == d || c == _captionColor) ? null : c;
    notifyListeners();
  }

  @override
  void dispose() {
    caption.dispose();
    super.dispose();
  }
}
