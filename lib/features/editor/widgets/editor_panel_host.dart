import 'package:flutter/material.dart';

import '../../../core/catalogue/catalogue_repository.dart';
import '../../../core/catalogue/models.dart';
import '../../../core/image/photo_source.dart';
import '../../../core/render/photo_adjust.dart';
import '../editor_controller.dart';
import '../panels/adjust_panel.dart';
import '../panels/caption_panel.dart';
import '../panels/filter_panel.dart';
import '../panels/foto_panel.dart';
import '../panels/layout_panel.dart';
import '../panels/skin_panel.dart';
import '../panels/tool_rail.dart';

/// Bottom panel host: the tool panel sized to its own content plus the
/// tool rail.
///
/// File and project mutations stay with the page: import/replace/crop/
/// remove arrive as callbacks; controller-only edits are wired here.
class EditorPanelHost extends StatefulWidget {
  final EditorController controller;
  final Catalogue catalogue;
  final String catalogBase;
  final void Function(List<int> slots) onGallery;
  final void Function(List<int> slots) onBooth;
  final void Function(int slot) onReplace;
  final void Function(int slot) onCrop;

  /// Reset button: clears grading + the slot's pan/zoom framing.
  final VoidCallback? onReset;
  final VoidCallback onPhotosChanged;
  final void Function(LayoutTemplate template) onPickLayout;
  final void Function(SkinDef skin) onPickSkin;

  const EditorPanelHost({
    super.key,
    required this.controller,
    required this.catalogue,
    required this.catalogBase,
    required this.onGallery,
    required this.onBooth,
    required this.onReplace,
    required this.onCrop,
    this.onReset,
    required this.onPhotosChanged,
    required this.onPickLayout,
    required this.onPickSkin,
  });

  @override
  State<EditorPanelHost> createState() => _EditorPanelHostState();
}

class _EditorPanelHostState extends State<EditorPanelHost> {
  /// Panel tidak boleh lebih pendek dari ini.
  static const _minPanelHeight = 96.0;

  /// Batas atas tinggi panel sebagai bagian dari tinggi layar.
  static const _maxScreenFraction = 0.45;

  /// Tinggi pilihan user lewat handle; null = ikut tinggi isi tool.
  double? _panelHeight;

  /// Tool yang tingginya dipin; pindah tool kembali ke tinggi isi.
  EditorTool? _pinnedTool;

  /// Tinggi konten tiap tool, dihitung dari tinggi widget yang dipakai
  /// panelnya. `Column`/`ListView` fill tidak memberi tinggi intrinsik,
  /// jadi angkanya ditulis di sini.
  static double _contentHeight(EditorController c) => switch (c.tool) {
        // fotoHint 1 baris (13sp) 18 + 8 + tombol + pad list 12*2.
        EditorTool.foto => c.hasSelection
            ? 12 + 18 + 8 + 56 + 12 // ikon 24 + 2 + label 14 + pad 8
            : 12 + 18 + 8 + 48 + 12, // OutlinedButton 48
        // pad 10 + judul 21 + pad 8 + tile 100 + 4 + teks 18 + pad 10.
        EditorTool.layout => 10 + 21 + 8 + 100 + 4 + 18 + 10,
        // carousel 144 + baris warna (27 + 6 + 36) x2 + pad bawah 12.
        EditorTool.bingkai => 144 + 69 + 69 + 12 + 16,
        // strip 84 + 2 + label 18 + pad 8/4 + slider row 48 + bottom pad 8.
        EditorTool.filter => 8 + 84 + 2 + 18 + 4 + 48 + 6,
        // SelectHint (ikon 40 + 12 + teks 18) atau strip 64 + slider 48.
        EditorTool.atur => c.hasSelection ? 64 + 48 + 4 : 70,
        // pad 12 + judul 18 + 2 toggle 48 + 4 + TextField 56 + pad 12.
        EditorTool.teks => 12 + 18 + 48 + 48 + 4 + 56 + 12,
      };

  Widget _panel(BuildContext context) {
    final c = widget.controller;
    return switch (c.tool) {
      EditorTool.foto => FotoPanel(
        selected: c.selected,
        canRemove: c.hasSelection,
        onGallery: () => widget.onGallery(c.targets(c.selected)),
        onBooth: () => widget.onBooth(c.targets(c.selected)),
        onReplace: c.hasSelection ? () => widget.onReplace(c.selected!) : null,
        onCrop: c.hasSelection ? () => widget.onCrop(c.selected!) : null,
        onMirror: c.hasSelection ? c.toggleMirror : null,
        onReset: c.hasSelection
            ? widget.onReset ?? c.resetAdjust
            : null,
        onRemove: () {
          c.removeAt(c.selected!);
          widget.onPhotosChanged();
        },
      ),
      EditorTool.layout => LayoutPanel(
        templates: c.sameCategoryTemplates,
        activeId: c.layout.id,
        onPick: widget.onPickLayout,
      ),
      EditorTool.bingkai => SkinPanel(
        skins: widget.catalogue.bingkaiSkins(
          widget.catalogue.activeEvent(DateTime.now())?.season,
        ),
        activeSkinId: c.skin.id,
        layout: c.layout,
        bgOptions: c.bgOptions,
        bgSelected: c.bgSelected,
        dateOptions: c.dateOptions,
        dateSelected: c.captionColor ?? c.dateDefault,
        captionPreview: c.caption.text.isEmpty
            ? (c.layout.caption?.resolve(
                  DateTime.now(),
                  locale: Localizations.localeOf(context).languageCode,
                ) ??
                '')
            : c.caption.text,
        captionPreviewColor: c.captionColor ?? c.dateDefault,
        onPickSkin: widget.onPickSkin,
        onPickBackground: c.toggleBackground,
        onPickCaptionColor: c.toggleCaptionColor,
        catalogBase: widget.catalogBase,
      ),
      EditorTool.filter => FilterPanel(
        filters: widget.catalogue.filters,
        activeId: c.hasSelection
            ? c.slotFilterId(c.selected!)
            : EditorController.defaultFilterId,
        hasSelection: c.hasSelection,
        photo: c.hasSelection
            ? PhotoSource.file(c.photos[c.selected!]!)
            : null,
        intensity: c.hasSelection ? c.slotAdjust(c.selected!).intensity : 1.0,
        onPick: (f) => c.pickFilter(f),
        onIntensity: (v) => c.setAdjust(
          c.slotAdjust(c.selected!).copyWith(intensity: v.clamp(0.0, 1.0)),
        ),
        onApplyAll: c.hasSelection
            ? () {
                final f = c.slotFilter(c.selected!);
                final a = c.slotAdjust(c.selected!);
                c.pickFilter(f, all: true);
                c.setAdjust(a, all: true);
              }
            : null,
      ),
      EditorTool.atur => AdjustPanel(
        adjust: c.hasSelection ? c.slotAdjust(c.selected!) : const PhotoAdjust(),
        hasSelection: c.hasSelection,
        onChanged: (a) => c.setAdjust(a),
        onReset: c.hasSelection
            ? widget.onReset ?? c.resetAdjust
            : null,
        onApplyAll:
            c.hasSelection ? () => c.setAdjust(c.slotAdjust(c.selected!), all: true) : null,
      ),
      EditorTool.teks => CaptionPanel(
        show: c.showCaption,
        useDate: c.useDate,
        controller: c.caption,
        onShowChanged: c.setShowCaption,
        onUseDateChanged: c.setUseDate,
        onTextChanged: c.onCaptionChanged,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final maxPanel = MediaQuery.sizeOf(context).height * _maxScreenFraction;
    final minPanel = _minPanelHeight.clamp(0.0, maxPanel).toDouble();
    final pinned = _pinnedTool == c.tool && _panelHeight != null;
    final panelH = (pinned ? _panelHeight! : _contentHeight(c))
        .clamp(minPanel, maxPanel)
        .toDouble();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainer,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _PanelDragHandle(
                key: const ValueKey('panelHandle'),
                onDragUpdate: (dy) => setState(() {
                  // Drag ke atas (dy < 0) menambah tinggi panel.
                  _pinnedTool = c.tool;
                  _panelHeight = (panelH - dy).clamp(minPanel, maxPanel);
                }),
              ),
              SizedBox(
                key: const ValueKey('panelContent'),
                height: panelH,
                child: _panel(context),
              ),
            ],
          ),
        ),
        ToolRail(tool: c.tool, onPick: c.setTool),
      ],
    );
  }
}

/// Grip untuk mengubah tinggi panel; `onDragUpdate` menerima delta dy
/// (negatif = ke atas).
class _PanelDragHandle extends StatelessWidget {
  final ValueChanged<double> onDragUpdate;

  const _PanelDragHandle({super.key, required this.onDragUpdate});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragUpdate: (d) => onDragUpdate(d.delta.dy),
      child: SizedBox(
        height: 20,
        child: Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
      ),
    );
  }
}
