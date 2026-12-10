import 'package:material_ui/material_ui.dart';

import '../../core/catalogue/models.dart';
import '../../core/image/photo_source.dart';
import '../../core/render/photo_adjust.dart';
import '../../core/image/image_loader.dart';
import '../../core/render/skin_painter.dart';
import '../../core/render/sticker_layer.dart';
import '../template_layers.dart';
import 'caption_geometry.dart';
import 'caption_pill.dart';
import 'slot_content.dart';
import 'slot_geometry.dart';
import 'slot_style.dart';
import 'slot_tile.dart';

/// Canvas view: skin dressing, slots, divider layers, stickers, caption.
///
/// Stateless by design: geometry, crop state and callbacks come from the
/// [TemplateCanvas] controller, so this widget only composes layers.
class TemplateCanvasView extends StatelessWidget {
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
  final bool hideChrome;
  final bool thumbnail;
  final Color? backgroundOverride;
  final Color? captionColor;

  /// Image loader override (golden tests pre-load assets); null = bundled.
  final AssetImageLoader? loader;

  /// Batas decode foto: 2048 editor/export, 512 tile Home.
  final int photoMaxEdge;

  /// Foto satu slot selesai dimuat/decode (tile Home memakai ini).
  final void Function(int slot)? onPhotoReady;

  /// Per-slot crop state (owned by the controller).
  final SlotGestureStore store;

  final void Function(int slot)? onScaleStart;
  final void Function(int slot, ScaleUpdateDetails details)? onScaleUpdate;
  final void Function(int slot, double slotW, double slotH)? onScaleEnd;

  const TemplateCanvasView({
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
    this.thumbnail = false,
    this.backgroundOverride,
    this.captionColor,
    this.loader,
    this.photoMaxEdge = 2048,
    this.onPhotoReady,
    required this.store,
    this.onScaleStart,
    this.onScaleUpdate,
    this.onScaleEnd,
  });

  @override
  Widget build(BuildContext context) {
    final scale = displayWidth / layout.canvasW;
    final h = layout.canvasH * scale;
    final caption = resolveCaption(layout, skin);
    final resolver = SlotGeometryResolver(layout: layout, skin: skin);
    return SizedBox(
      width: displayWidth,
      height: h,
      child: Stack(
        children: [
          // Purely visual layers must not steal slot taps: a
          // CustomPaint with a painter hit-tests its whole bounds.
          Positioned.fill(
            child: IgnorePointer(
              child: SkinBackground(
                layout: layout,
                skin: skin,
                scale: scale,
                backgroundOverride: backgroundOverride,
                loader: loader,
              ),
            ),
          ),
          for (var i = 0; i < layout.slots.length; i++)
            _slot(i, scale, resolver),
          Positioned.fill(
            child: IgnorePointer(
              child: TemplateLayers(
                layout: layout,
                sx: scale,
                sy: scale,
                loader: loader,
              ),
            ),
          ),
          // The original app paints the date pill last: on `beach_day` the
          // white pill sits on the footer sand and on `happy_thanksgiving`
          // on the turkey, so decor never covers it.
          Positioned.fill(
            child: IgnorePointer(
              child: StickerLayer(
                layout: layout,
                skin: skin,
                scale: scale,
                loader: loader,
              ),
            ),
          ),
          if (caption != null) _pill(caption, scale),
        ],
      ),
    );
  }

  Widget _pill(CaptionDef caption, double scale) => CaptionPill(
    caption: caption,
    // Pill tanggal hanya ada bila skin punya plate (`candy_stripe` putih,
    // `jack_o_lantern` #241733, `beach_day` putih). Tanpa plate app asli
    // menulis tanggal langsung di atas kanvas: skin legacy `seoul_pastel`/
    // `notebook` dan skin tema `film_roll`/`starry_night`/`boo` (77 capture
    // `ref_themes`) tidak punya pill, walau skin tema selalu ber-`bands`.
    themed: _captionPlate() != null,
    text: captionText,
    scale: scale,
    accent: skin.accent,
    colorOverride: captionColor,
    plateColor: _captionPlate(),
  );

  Widget _slot(int i, double scale, SlotGeometryResolver resolver) {
    final geometry = resolver.resolve(i, layout.slots[i]);
    final selected = selectedSlot == i;
    final style = SlotStyle.resolve(
      layout: layout,
      skin: skin,
      geometry: geometry,
      scale: scale,
      selected: selected,
      slotIndex: i,
      backgroundOverride: backgroundOverride,
      thumbnail: thumbnail,
    );
    final photo = i < photos.length ? photos[i] : null;
    final swPx = geometry.w * scale;
    final shPx = geometry.h * scale;
    final content = photo == null
        ? null
        : buildPhotoContent(
            photo: photo,
            filter: i < filters.length ? filters[i] : filters.first,
            adjust: i < adjusts.length ? adjusts[i] : const PhotoAdjust(),
            crop: store.cropOf(i),
            mirrored: i < mirrored.length && mirrored[i],
            width: swPx,
            height: shPx,
            live: store.liveOf(i),
            maxEdge: photoMaxEdge,
            onReady: onPhotoReady == null ? null : () => onPhotoReady!(i),
          );
    return SlotTile(
      geometry: geometry,
      style: style,
      scale: scale,
      filled: photo != null,
      selected: selected,
      hideChrome: hideChrome,
      thumbnail: thumbnail,
      onTap: onSlotTap == null ? null : () => onSlotTap!(i),
      onScaleStart: (_) => onScaleStart?.call(i),
      onScaleUpdate: (d) => onScaleUpdate?.call(i, d),
      onScaleEnd: (_) => onScaleEnd?.call(i, swPx, shPx),
      child: content,
    );
  }

  /// Caption pill background: the skin plate color when the new engine
  /// defines one (matches Play's cream pill), else white.
  Color? _captionPlate() {
    final plate = skin.raw['plate'] as Map?;
    if (plate == null) return null;
    return parseHex(plate['color'] as String?);
  }
}
