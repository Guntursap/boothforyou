import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/catalogue/models.dart';
import '../../core/image/image_loader.dart';

/// Template divider/overlay layers, mirroring the layer pass of
/// `template_renderer.dart`. `fill` draws immediately; `asset` layers
/// resolve via [loader] (default: bundled, lalu remote [catalogBase]
/// dengan cache disk — lihat `AssetImageLoader`). Painted in ascending `z`.
class TemplateLayers extends StatefulWidget {
  final LayoutTemplate layout;
  final double sx;
  final double sy;
  final String catalogBase;
  final AssetImageLoader? loader;

  const TemplateLayers({
    super.key,
    required this.layout,
    required this.sx,
    required this.sy,
    this.catalogBase = '',
    this.loader,
  });

  @override
  State<TemplateLayers> createState() => _TemplateLayersState();
}

class _TemplateLayersState extends State<TemplateLayers> {
  static final Map<String, CatalogueImageLoader> _defaults = {};
  Map<String, ui.Image> _imgs = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(TemplateLayers old) {
    super.didUpdateWidget(old);
    if (old.layout != widget.layout ||
        old.catalogBase != widget.catalogBase ||
        old.loader != widget.loader) {
      _load();
    }
  }

  Future<void> _load() async {
    final loader = widget.loader ??
        _defaults.putIfAbsent(widget.catalogBase,
            () => CatalogueImageLoader(catalogBase: widget.catalogBase));
    final paths = {
      for (final m in widget.layout.layers)
        if (m['type'] == 'asset' && (m['asset'] is String))
          (m as Map)['asset'] as String
    };
    if (paths.isEmpty) return;
    final loaded = <String, ui.Image>{};
    for (final p in paths) {
      try {
        final img = await loader.load(p);
        if (img == null) continue;
        loaded[p] = img;
      } catch (_) {}
    }
    if (mounted) setState(() => _imgs = loaded);
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _LayersPainter(
        layout: widget.layout,
        sx: widget.sx,
        sy: widget.sy,
        images: _imgs,
      ),
    );
  }
}

class _LayersPainter extends CustomPainter {
  final LayoutTemplate layout;
  final double sx;
  final double sy;
  final Map<String, ui.Image> images;

  _LayersPainter({
    required this.layout,
    required this.sx,
    required this.sy,
    required this.images,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final layers = List<Map>.from(layout.layers)
      ..sort((a, b) => _z(a).compareTo(_z(b)));
    for (final m in layers) {
      final type = m['type'];
      if (type == 'fill') {
        canvas.drawRect(
          _rect(m),
          Paint()..color = parseHex(m['color'] as String?),
        );
      } else if (type == 'asset') {
        final img = images[m['asset'] as String? ?? ''];
        if (img == null) continue;
        final dst = _rect(m);
        // Cover-fit the tile into its rect.
        final sw = img.width.toDouble();
        final sh = img.height.toDouble();
        final s = dst.width / sw > dst.height / sh
            ? dst.width / sw
            : dst.height / sh;
        final dw = sw * s;
        final dh = sh * s;
        canvas.save();
        canvas.clipRect(dst);
        canvas.drawImageRect(
          img,
          Rect.fromLTWH(0, 0, sw, sh),
          Rect.fromLTWH(
              dst.left + (dst.width - dw) / 2,
              dst.top + (dst.height - dh) / 2,
              dw,
              dh),
          Paint()..filterQuality = FilterQuality.medium,
        );
        canvas.restore();
      }
    }
  }

  static double _z(Map m) =>
      ((m['z'] as num?)?.toDouble() ?? 0);

  Rect _rect(Map m) => Rect.fromLTWH(
        (m['x'] as num).toDouble() * sx,
        (m['y'] as num).toDouble() * sy,
        (m['width'] as num).toDouble() * sx,
        (m['height'] as num).toDouble() * sy,
      );

  @override
  bool shouldRepaint(covariant _LayersPainter old) =>
      old.layout != layout ||
      old.sx != sx ||
      old.sy != sy ||
      old.images != images;
}
