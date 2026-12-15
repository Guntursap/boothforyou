import 'package:material_ui/material_ui.dart';

import '../../../core/catalogue/catalogue_repository.dart';
import '../../../core/catalogue/models.dart';
import '../../../core/image/photo_source.dart';
import '../../../core/render/photo_adjust.dart';
import '../../../core/theme/app_tokens.dart';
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
  final void Function(List<int> slots) onGallery;
  final void Function(List<int> slots) onBooth;
  final void Function(int slot) onReplace;
  final void Function(int slot) onCrop;

  /// Reset button: clears grading + the slot's pan/zoom framing.
  final VoidCallback? onReset;
  final VoidCallback onPhotosChanged;
  final void Function(LayoutTemplate template) onPickLayout;
  final void Function(SkinDef skin) onPickSkin;
  final Set<String> lockedSkinIds;
  final Set<String> lockedTemplateIds;

  const EditorPanelHost({
    super.key,
    required this.controller,
    required this.catalogue,
    required this.onGallery,
    required this.onBooth,
    required this.onReplace,
    required this.onCrop,
    this.onReset,
    required this.onPhotosChanged,
    required this.onPickLayout,
    required this.onPickSkin,
    this.lockedSkinIds = const {},
    this.lockedTemplateIds = const {},
  });

  @override
  State<EditorPanelHost> createState() => _EditorPanelHostState();
}

class _EditorPanelHostState extends State<EditorPanelHost> {
  /// Panel tidak boleh lebih pendek dari ini.
  static const _minPanelHeight = 96.0;

  /// Batas atas tinggi panel sebagai bagian dari tinggi layar.
  static const _maxScreenFraction = 0.45;

  /// Theme terpilih di tombol kategori Bingkai; `'all'` = tanpa saring.
  /// Diingat selama editor terbuka (ganti tool tidak mereset).
  String _skinTheme = 'all';

  /// Tinggi panel per tool. Baris opsional ikut menentukan tinggi (baris
  /// warna tanggal hilang pada layout tanpa caption, isi Teks memendek saat
  /// toggle show mati); memilih/menghapus foto tidak mengubahnya.
  static double _panelHeight(EditorController c) => switch (c.tool) {
        // hint 18 + 8 + tombol 5 ikon + pad list 12*2.
        EditorTool.foto => 120,
        // pad 10 + judul 21 + pad 8 + tile 100 + 4 + teks 18 + pad 10.
        EditorTool.layout => 171,
        // tombol kategori 44 + pad 8 + carousel 140 + 2 baris warna (80 + 87)
        // + pad bawah 12; tanpa caption baris warna tanggal hilang.
        EditorTool.bingkai => c.layout.caption != null ? 371 : 284,
        // strip 84 + 2 + label 18 + pad 8/4 + slider row 48 + bottom pad 8.
        EditorTool.filter => 170,
        // strip 64 + slider 48 + pad 4.
        EditorTool.atur => 116,
        // pad 12 + judul 19 + 2 toggle 48 + 4 + TextField 48 + pad 12; tanpa
        // toggle tanggal dan TextField isinya 91 (dipangkas ke minPanel).
        EditorTool.teks => c.showCaption ? 198 : 91,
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
        lockedTemplateIds: widget.lockedTemplateIds,
      ),
      EditorTool.bingkai => _bingkaiPanel(context, c),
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

  /// Carousel Bingkai + tombol kategori theme. Theme terpilih yang tidak ada
  /// lagi (mis. skin unduhan berubah setelah sync) jatuh ke 'all'.
  Widget _bingkaiPanel(BuildContext context, EditorController c) {
    final season = widget.catalogue.activeEvent(DateTime.now())?.season;
    final allSkins = widget.catalogue.bingkaiSkins(season);
    final counts = <String, int>{'all': allSkins.length};
    for (final s in allSkins) {
      if (s.theme.isEmpty) continue;
      counts.update(s.theme, (v) => v + 1, ifAbsent: () => 1);
    }
    final remoteCount = [for (final s in allSkins) if (s.isRemote) s].length;
    final themes = ['all', ...widget.catalogue.skinThemes];
    final canPickRemote =
        _skinTheme == downloadedSkinFilterId && remoteCount > 0;
    final theme = themes.contains(_skinTheme) || canPickRemote
        ? _skinTheme
        : 'all';
    return SkinPanel(
      skins: filterSkinsByTheme(allSkins, theme),
      themes: themes,
      themeCounts: counts,
      remoteCount: remoteCount,
      selectedTheme: theme,
      onPickTheme: (t) => setState(() => _skinTheme = t),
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
      lockedSkinIds: widget.lockedSkinIds,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final maxPanel = MediaQuery.sizeOf(context).height * _maxScreenFraction;
    final minPanel = _minPanelHeight.clamp(0.0, maxPanel).toDouble();
    final panelH = _panelHeight(c).clamp(minPanel, maxPanel).toDouble();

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
              const _PanelHandle(key: ValueKey('panelHandle')),
              AnimatedSize(
                duration: AppTokens.motionBase,
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: SizedBox(
                  key: const ValueKey('panelContent'),
                  height: panelH,
                  child: AnimatedSwitcher(
                    duration: AppTokens.motionFast,
                    reverseDuration: Duration.zero,
                    child: KeyedSubtree(
                      key: ValueKey(c.tool),
                      child: _panel(context),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        ToolRail(tool: c.tool, onPick: c.setTool),
      ],
    );
  }
}

/// Grip visual sheet. Tinggi panel tetap per tool, jadi grip ini tidak
/// lagi menerima gesture.
class _PanelHandle extends StatelessWidget {
  const _PanelHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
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
    );
  }
}
