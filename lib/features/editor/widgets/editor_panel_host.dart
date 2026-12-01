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

/// Bottom panel host: measured Play chrome height plus the tool switch.
///
/// File and project mutations stay with the page: import/replace/crop/
/// remove arrive as callbacks; controller-only edits are wired here.
class EditorPanelHost extends StatelessWidget {
  final EditorController controller;
  final Catalogue catalogue;
  final String catalogBase;
  final void Function(List<int> slots) onGallery;
  final void Function(List<int> slots) onBooth;
  final void Function(int slot) onReplace;
  final void Function(int slot) onCrop;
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
    required this.onPhotosChanged,
    required this.onPickLayout,
    required this.onPickSkin,
  });

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Container(
      // Play parity: panel heights match the original's measured
      // chrome (Bingkai 302, others 170) so the canvas viewport
      // (and its fit) follows automatically.
      height: c.tool == EditorTool.bingkai ? 302 : 170,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: switch (c.tool) {
        EditorTool.foto => FotoPanel(
          selected: c.selected,
          canRemove: c.hasSelection,
          onGallery: () => onGallery(c.targets(c.selected)),
          onBooth: () => onBooth(c.targets(c.selected)),
          onReplace:
              c.hasSelection ? () => onReplace(c.selected!) : null,
          onCrop: c.hasSelection ? () => onCrop(c.selected!) : null,
          onMirror: c.hasSelection ? c.toggleMirror : null,
          onReset: c.hasSelection ? c.resetAdjust : null,
          onRemove: () {
            c.removeAt(c.selected!);
            onPhotosChanged();
          },
        ),
        EditorTool.layout => LayoutPanel(
          templates: c.sameCategoryTemplates,
          activeId: c.layout.id,
          onPick: onPickLayout,
        ),
        EditorTool.bingkai => SkinPanel(
          skins: catalogue.bingkaiSkins(
            catalogue.activeEvent(DateTime.now())?.season,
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
          onPickSkin: onPickSkin,
          onPickBackground: c.toggleBackground,
          onPickCaptionColor: c.toggleCaptionColor,
          catalogBase: catalogBase,
        ),
        EditorTool.filter => FilterPanel(
          filters: catalogue.filters,
          activeId: c.hasSelection
              ? c.slotFilterId(c.selected!)
              : EditorController.defaultFilterId,
          hasSelection: c.hasSelection,
          photo: c.hasSelection
              ? PhotoSource.file(c.photos[c.selected!]!)
              : null,
          intensity:
              c.hasSelection ? c.slotAdjust(c.selected!).intensity : 1.0,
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
          adjust:
              c.hasSelection ? c.slotAdjust(c.selected!) : const PhotoAdjust(),
          hasSelection: c.hasSelection,
          onChanged: (a) => c.setAdjust(a),
          onReset: c.hasSelection ? c.resetAdjust : null,
          onApplyAll: c.hasSelection
              ? () => c.setAdjust(c.slotAdjust(c.selected!), all: true)
              : null,
        ),
        EditorTool.teks => CaptionPanel(
          show: c.showCaption,
          useDate: c.useDate,
          controller: c.caption,
          onShowChanged: c.setShowCaption,
          onUseDateChanged: c.setUseDate,
          onTextChanged: c.onCaptionChanged,
        ),
      },
    );
  }
}
