import 'package:flutter/material.dart';

import '../../core/catalogue/models.dart';
import '../../core/image/photo_source.dart';
import '../../core/render/photo_adjust.dart';
import 'canvas/slot_content.dart';
import 'canvas/template_canvas_view.dart';

/// Full editor canvas: skin dressing, gesture-editable photos
/// (pan/zoom committed per slot), divider layers, stickers, caption.
/// Export captures this subtree via RepaintBoundary.
///
/// Controller only: crop/gesture state lives in [SlotGestureStore];
/// rendering is delegated to [TemplateCanvasView].
class TemplateCanvas extends StatefulWidget {
  final LayoutTemplate layout;
  final SkinDef skin;
  final List<FilterDef> filters;
  final List<PhotoAdjust> adjusts;
  final List<bool> mirrored;
  final List<PhotoSource?> photos;
  final String captionText;
  final int? selectedSlot;
  final void Function(int slot)? onSlotTap;
  final double displayWidth;

  /// When true (export capture): no selection ring, no empty-slot plus
  /// or fill — empty slots show the skin background, like the original.
  final bool hideChrome;

  /// "Latar" background override (Bingkai panel). Null = skin background.
  final Color? backgroundOverride;

  /// "Warna tanggal" caption override. Null = caption default.
  final Color? captionColor;

  /// Remote catalogue base for `asset` layers in remote form.
  final String catalogBase;

  const TemplateCanvas({
    super.key,
    required this.layout,
    required this.skin,
    required this.filters,
    this.adjusts = const [],
    this.mirrored = const [],
    required this.photos,
    required this.captionText,
    this.selectedSlot,
    this.onSlotTap,
    this.displayWidth = 300,
    this.hideChrome = false,
    this.backgroundOverride,
    this.captionColor,
    this.catalogBase = '',
  });

  @override
  State<TemplateCanvas> createState() => _TemplateCanvasState();
}

class _TemplateCanvasState extends State<TemplateCanvas> {
  final SlotGestureStore _store = SlotGestureStore();

  void _onScaleStart(int slot) {
    _store.start(slot);
  }

  void _onScaleUpdate(int slot, ScaleUpdateDetails details) {
    setState(() => _store.update(slot, details));
  }

  void _onScaleEnd(int slot, double slotW, double slotH) {
    setState(() => _store.end(slot, slotW, slotH));
  }

  @override
  Widget build(BuildContext context) {
    return TemplateCanvasView(
      layout: widget.layout,
      skin: widget.skin,
      filters: widget.filters,
      adjusts: widget.adjusts,
      mirrored: widget.mirrored,
      photos: widget.photos,
      captionText: widget.captionText,
      selectedSlot: widget.selectedSlot,
      onSlotTap: widget.onSlotTap,
      displayWidth: widget.displayWidth,
      hideChrome: widget.hideChrome,
      backgroundOverride: widget.backgroundOverride,
      captionColor: widget.captionColor,
      catalogBase: widget.catalogBase,
      store: _store,
      onScaleStart: _onScaleStart,
      onScaleUpdate: _onScaleUpdate,
      onScaleEnd: _onScaleEnd,
    );
  }
}
