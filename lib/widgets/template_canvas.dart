import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/catalogue/models.dart';
import '../../core/filter/lut_filter.dart';
import '../../core/image/photo_source.dart';
import '../../core/render/photo_adjust.dart';
import '../../core/render/skin_painter.dart';
import '../../core/render/sticker_layer.dart';
import 'template_layers.dart';
/// Full editor canvas, mirroring `template_canvas.dart`: skin dressing,
/// gesture-editable photos (pan/zoom committed per slot), divider layers,
/// stickers, caption. Export captures this subtree via RepaintBoundary.
class TemplateCanvas extends StatefulWidget {
  final LayoutTemplate layout;
  final SkinDef skin;
  final FilterDef filter;
  final PhotoAdjust adjust;
  final List<PhotoSource?> photos;
  final String captionText;
  final int? selectedSlot;
  final void Function(int slot)? onSlotTap;
  final double displayWidth;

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
    required this.filter,
    this.adjust = const PhotoAdjust(),
    required this.photos,
    required this.captionText,
    this.selectedSlot,
    this.onSlotTap,
    this.displayWidth = 300,
    this.backgroundOverride,
    this.captionColor,
    this.catalogBase = '',
  });
  @override
  State<TemplateCanvas> createState() => _TemplateCanvasState();
}

class _LiveGesture {
  SlotCrop base;
  Offset acc;
  double factor;
  _LiveGesture(this.base)
      : acc = Offset.zero,
        factor = 1;
}

class _TemplateCanvasState extends State<TemplateCanvas> {
  final Map<int, SlotCrop> _crops = {};
  final Map<int, _LiveGesture> _live = {};

  SlotCrop _cropOf(int i) => _crops[i] ?? const SlotCrop();

  void _onScaleStart(int i) {
    _live[i] = _LiveGesture(_cropOf(i));
  }

  void _onScaleUpdate(int i, ScaleUpdateDetails d, double slotW,
      double slotH) {
    final live = _live[i];
    if (live == null) return;
    setState(() {
      live.factor = d.scale.clamp(0.5, 4.0);
      live.acc += d.focalPointDelta;
    });
  }

  void _onScaleEnd(int i, double slotW, double slotH) {
    final live = _live.remove(i);
    if (live == null) return;
    setState(() {
      _crops[i] = SlotCrop(
        scale: (live.base.scale * live.factor).clamp(1.0, 4.0),
        dx: live.base.dx + live.acc.dx / slotW,
        dy: live.base.dy + live.acc.dy / slotH,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final layout = widget.layout;
    final scale = widget.displayWidth / layout.canvasW;
    final w = widget.displayWidth;
    final h = layout.canvasH * scale;
    return SizedBox(
      width: w,
      height: h,
      child: Stack(
        children: [
          // Purely visual layers must not steal slot taps: a
          // CustomPaint with a painter hit-tests its whole bounds.
          Positioned.fill(
            child: IgnorePointer(
              child: SkinBackground(
                  layout: layout,
                  skin: widget.skin,
                  scale: scale,
                  backgroundOverride: widget.backgroundOverride),
            ),
          ),
          for (var i = 0; i < layout.slots.length; i++)
            _slot(layout.slots[i], i, scale),
          Positioned.fill(
            child: IgnorePointer(
              child: TemplateLayers(
                  layout: layout,
                  sx: scale,
                  sy: scale,
                  catalogBase: widget.catalogBase),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: StickerLayer(
                  layout: layout, skin: widget.skin, scale: scale),
            ),
          ),
          if (layout.caption != null)
            _caption(layout.caption!, scale),
        ],
      ),
    );
  }

  Widget _slot(SlotRect s, int i, double scale) {
    final sw = s.w * scale;
    final sh = s.h * scale;
    final f = i < widget.photos.length ? widget.photos[i] : null;
    final live = _live[i];
    Widget content;
    final radius = r.displayRadius(scale);
    final border = (swPx * 0.012).clamp(2.0, 5.0);
    final selected = widget.selectedSlot == i;
    // Empty slot: light backgrounds get a grey fill with a grey plus and
    final bg =
        widget.backgroundOverride ?? widget.skin.background;
    final light = bg.computeLuminance() > 0.6;
    const cream = Color(0xFFF5E8D5);
    if (f == null) {
      content = Container(
        decoration: BoxDecoration(
          color: light ? const Color(0xFFEEEEEE) : null,
          borderRadius: BorderRadius.all(radius),
          border: light && !selected
              ? null
              : Border.all(
                  color: selected
                      ? const Color(0xFFF0A35E)
                      : cream,
                  width: selected ? border + 1 : border,
                ),
        ),
        child: Center(
          child: Text('+',
              style: TextStyle(
                  color: light
                      ? const Color(0xFFBDBDBD)
                      : cream,
                  fontSize: 28)),
        ),
      );
    } else {
      content = FilteredPhoto(
        photo: f,
        filter: widget.filter,
        adjust: widget.adjust,
        crop: _cropOf(i),
        width: sw,
        height: sh,
      );
      if (live != null) {
        content = Transform(
          transform: Matrix4.identity()
            ..translateByDouble(live.acc.dx, live.acc.dy, 0, 1)
            ..scaleByDouble(live.factor, live.factor, 1, 1),
          alignment: Alignment.center,
          child: content,
        );
      }
    }
    return Positioned(
      left: s.x * scale,
      top: s.y * scale,
      width: sw,
      height: sh,
      child: GestureDetector(
        // Opaque: filled photos paint without hit-testing, so the
        // detector must claim its own rect (empty slots hit via '+').
        behavior: HitTestBehavior.opaque,
        onTap: widget.onSlotTap == null
            ? null
            : () => widget.onSlotTap!(i),
        onScaleStart: f == null ? null : (_) => _onScaleStart(i),
        onScaleUpdate: f == null
            ? null
            : (d) => _onScaleUpdate(i, d, sw, sh),
        onScaleEnd: f == null
            ? null
            : (_) => _onScaleEnd(i, sw, sh),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.all(radius),
            border: (f != null || selected)
                ? Border.all(
                    color: selected
                        ? const Color(0xFFF0A35E)
                        : const Color(0xFFF5E8D5),
                    width: selected ? border + 1 : border,
                  )
                : null,
          ),
          clipBehavior: Clip.antiAlias,
          child: content,
        ),
      ),
    );
  }

  Widget _caption(CaptionDef c, double scale) {
    final text = widget.captionText;
    if (text.isEmpty) return const SizedBox.shrink();
    final align = switch (c.align) {
      'left' => TextAlign.left,
      'right' => TextAlign.right,
      _ => TextAlign.center,
    };
    return Positioned(
      left: c.x * scale,
      top: c.y * scale,
      width: c.w * scale,
      height: c.h * scale,
      child: Center(
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: (c.fontSize * scale * 0.9).clamp(6.0, 28.0),
            vertical: (c.fontSize * scale * 0.35).clamp(2.0, 10.0),
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            text,
            textAlign: align,
            style: TextStyle(
              fontSize: (c.fontSize * scale).clamp(6.0, 40.0),
              letterSpacing: c.letterSpacing * scale,
              color: widget.captionColor ??
                  (c.useAccent ? widget.skin.accent : Colors.black87),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
