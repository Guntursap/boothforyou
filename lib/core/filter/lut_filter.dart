import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../catalogue/models.dart';
import '../image/image_loader.dart';
import '../image/photo_cache.dart';
import '../image/photo_source.dart';
import '../render/photo_adjust.dart';

/// GPU photo grading from the original `lut_filter.frag`: 64-slice 3D LUT
/// mixed by intensity, plus brightness/contrast/saturation/warmth/vignette/
/// grain stages driven by the Atur panel. The photo is cover-cropped to the
/// slot aspect (plus the committed gesture crop), capped at [maxEdge].
/// Anything failing falls back to the plain photo ([PhotoSource.image]).
/// Decode cache injectable via [cache]; LUT assets via [lutLoader].
class FilteredPhoto extends StatefulWidget {
  final PhotoSource photo;
  final FilterDef filter;
  final PhotoAdjust adjust;
  final SlotCrop crop;
  final double width;
  final double height;
  final int maxEdge;
  final PhotoImageCache? cache;
  final AssetImageLoader? lutLoader;

  /// Dipanggil sekali setiap decode selesai (termasuk saat gagal).
  final VoidCallback? onReady;

  const FilteredPhoto({
    super.key,
    required this.photo,
    required this.filter,
    this.adjust = const PhotoAdjust(),
    this.crop = const SlotCrop(),
    required this.width,
    required this.height,
    this.maxEdge = 2048,
    this.cache,
    this.lutLoader,
    this.onReady,
  });

  @override
  State<FilteredPhoto> createState() => _FilteredPhotoState();
}

class _FilteredPhotoState extends State<FilteredPhoto> {
  static ui.FragmentProgram? _program;
  static const _bundled = BundledImageLoader();

  Future<ui.FragmentShader?>? _future;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  @override
  void didUpdateWidget(FilteredPhoto old) {
    super.didUpdateWidget(old);
    if (old.photo.key != widget.photo.key ||
        old.filter.id != widget.filter.id ||
        old.adjust != widget.adjust ||
        old.crop.key != widget.crop.key ||
        old.width != widget.width ||
        old.height != widget.height) {
      _prepare();
    }
  }

  void _prepare() {
    _future = _build().then((s) {
      widget.onReady?.call();
      return s;
    });
  }

  Future<ui.FragmentShader?> _build() async {
    try {
      _program ??= await ui.FragmentProgram.fromAsset(
          'assets/shaders/lut_filter.frag');
      final cache = widget.cache ?? PhotoImageCache.shared;
      final lutLoader = widget.lutLoader ?? _bundled;
      final uni = widget.adjust.uniforms;
      final lut = widget.filter.lut == null
          ? null
          : await cache.lut(widget.filter.lut!, lutLoader);
      final photo = await cache.coverCrop(widget.photo,
          widget.width / widget.height, widget.crop,
          maxEdge: widget.maxEdge);
      final s = _program!.fragmentShader();
      // Declaration order in lut_filter.frag: floats first, then samplers.
      s.setFloat(0, widget.width); // uSize
      s.setFloat(1, widget.height);
      s.setFloat(2, 0); // uFlipY
      s.setFloat(3, lut == null ? 0 : 1); // uHasLut
      for (var i = 0; i < uni.length; i++) {
        s.setFloat(4 + i, uni[i]); // intensity..seed
      }
      s.setImageSampler(0,
          lut ?? (await cache.blank())); // uLut (dummy when unused)
      s.setImageSampler(1, photo); // uImage
      return s;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: FutureBuilder<ui.FragmentShader?>(
        future: _future,
        builder: (_, snap) {
          final s = snap.data;
          if (s == null) {
            return Image(image: widget.photo.image, fit: BoxFit.cover);
          }
          return CustomPaint(
            size: Size(widget.width, widget.height),
            painter: _LutPainter(s),
          );
        },
      ),
    );
  }
}

class _LutPainter extends CustomPainter {
  final ui.FragmentShader shader;
  _LutPainter(this.shader);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant _LutPainter old) => old.shader != shader;
}
