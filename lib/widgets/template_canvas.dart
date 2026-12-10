import 'package:material_ui/material_ui.dart';

import '../../core/catalogue/models.dart';
import '../../core/image/photo_source.dart';
import '../../core/render/photo_adjust.dart';
import '../core/image/image_loader.dart';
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

  /// Saved framing per slot (project restore). Applied on build and again
  /// whenever the list changes, so a restore that lands after the first
  /// frame still reaches the slot.
  final List<SlotCrop> initialCrops;

  /// Committed pan/zoom of one slot (gesture end). The owner persists it.
  final void Function(int slot, SlotCrop crop)? onCropChanged;
  final List<PhotoSource?> photos;
  final String captionText;
  final int? selectedSlot;
  final void Function(int slot)? onSlotTap;
  final double displayWidth;

  /// When true (export capture): no selection ring, no empty-slot plus
  /// or fill — empty slots show the skin background, like the original.
  final bool hideChrome;

  /// Panel mini render (Bingkai carousel): keeps the slot frame/fill, drops
  /// the empty-slot plus, and tints empty slots like the original tiles
  /// (`ref_colour_panel/README.md`).
  final bool thumbnail;

  /// "Latar" background override (Bingkai panel). Null = skin background.
  final Color? backgroundOverride;

  /// "Warna tanggal" caption override. Null = caption default.
  final Color? captionColor;

  /// Image loader override (golden tests pre-load assets); null = bundled.
  final AssetImageLoader? loader;

  /// Batas decode foto: 2048 editor/export, 512 tile Home.
  final int photoMaxEdge;

  /// Foto satu slot selesai dimuat/decode (tile Home memakai ini).
  final void Function(int slot)? onPhotoReady;

  const TemplateCanvas({
    super.key,
    required this.layout,
    required this.skin,
    required this.filters,
    this.adjusts = const [],
    this.mirrored = const [],
    this.initialCrops = const [],
    this.onCropChanged,
    required this.photos,
    required this.captionText,
    this.selectedSlot,
    this.onSlotTap,
    this.displayWidth = 300,
    this.hideChrome = false,
    this.thumbnail = false,
    this.backgroundOverride,
    this.captionColor,
    this.loader,
    this.photoMaxEdge = 2048,
    this.onPhotoReady,
  });

  @override
  State<TemplateCanvas> createState() => TemplateCanvasState();
}

class TemplateCanvasState extends State<TemplateCanvas> {
  final SlotGestureStore _store = SlotGestureStore();

  @override
  void initState() {
    super.initState();
    _applyCrops();
  }

  @override
  void didUpdateWidget(TemplateCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    _applyCrops();
  }

  /// Mirrors [TemplateCanvas.initialCrops] into the store. The owner is the
  /// source of truth (it also resets a slot when its photo is swapped), so
  /// a restore landing after the first frame still reaches the slot.
  void _applyCrops() {
    for (var i = 0; i < widget.photos.length; i++) {
      final wanted = i < widget.initialCrops.length
          ? widget.initialCrops[i]
          : const SlotCrop();
      if (_store.cropOf(i).key != wanted.key) _store.set(i, wanted);
    }
  }

  void _onScaleStart(int slot) {
    _store.start(slot);
  }

  void _onScaleUpdate(int slot, ScaleUpdateDetails details) {
    setState(() => _store.update(slot, details));
  }

  void _onScaleEnd(int slot, double slotW, double slotH) {
    setState(() => _store.end(slot, slotW, slotH));
    widget.onCropChanged?.call(slot, _store.cropOf(slot));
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
      thumbnail: widget.thumbnail,
      backgroundOverride: widget.backgroundOverride,
      captionColor: widget.captionColor,
      loader: widget.loader,
      photoMaxEdge: widget.photoMaxEdge,
      onPhotoReady: widget.onPhotoReady,
      store: _store,
      onScaleStart: _onScaleStart,
      onScaleUpdate: _onScaleUpdate,
      onScaleEnd: _onScaleEnd,
    );
  }
}
