import 'dart:ui' as ui;

import '../render/photo_adjust.dart';
import 'image_loader.dart';
import 'photo_source.dart';

/// Bounded decode cache untuk pipeline foto. Kebijakan sama seperti
/// cache statis lama: full ≤ [maxFullEntries] (evict buang + dispose,
/// crop ikut dibuang), crop ≤ [maxCropEntries] (evict buang).
/// Inject via `FilteredPhoto(cache: ...)`; default [shared].
class PhotoImageCache {
  PhotoImageCache({this.maxFullEntries = 8, this.maxCropEntries = 24});

  final int maxFullEntries;
  final int maxCropEntries;

  final Map<String, ui.Image> _full = {};
  final Map<String, ui.Image> _crop = {};
  final Map<String, ui.Image> _lut = {};
  ui.Image? _blank;

  static final PhotoImageCache shared = PhotoImageCache();

  Future<ui.Image> full(PhotoSource src, {required int maxEdge}) async {
    final key = '${src.key}|$maxEdge';
    final hit = _full[key];
    if (hit != null) return hit;
    final codec = await ui.instantiateImageCodec(await src.readBytes(),
        targetWidth: maxEdge);
    final img = (await codec.getNextFrame()).image;
    if (_full.length >= maxFullEntries) {
      for (final v in _full.values) {
        v.dispose();
      }
      _full.clear();
      _crop.clear();
    }
    _full[key] = img;
    return img;
  }

  Future<ui.Image> coverCrop(
      PhotoSource src, double aspect, SlotCrop crop,
      {required int maxEdge}) async {
    final key = '${src.key}|$maxEdge|${aspect.toStringAsFixed(3)}|${crop.key}';
    final hit = _crop[key];
    if (hit != null) return hit;
    final s = await full(src, maxEdge: maxEdge);
    final sw = s.width.toDouble();
    final sh = s.height.toDouble();
    double cw, ch, dx, dy;
    if (sw / sh > aspect) {
      ch = sh;
      cw = sh * aspect;
    } else {
      cw = sw;
      ch = cw / aspect;
    }
    dx = (sw - cw) / 2;
    dy = (sh - ch) / 2;
    // Gesture: zoom into the cover window, then pan (clamped). dx/dy are
    // drags as a fraction of the slot, so 1 slot width of travel moves the
    // window by its own width; the drag distance matches one-to-one.
    final sc = crop.scale.clamp(1.0, 4.0);
    cw /= sc;
    ch /= sc;
    dx = dx - crop.dx * cw;
    dy = dy - crop.dy * ch;
    dx = dx.clamp(0.0, sw - cw);
    dy = dy.clamp(0.0, sh - ch);
    final rec = ui.PictureRecorder();
    ui.Canvas(rec).drawImageRect(
      s,
      ui.Rect.fromLTWH(dx, dy, cw, ch),
      ui.Rect.fromLTWH(0, 0, cw, ch),
      ui.Paint()..filterQuality = ui.FilterQuality.high,
    );
    final out =
        await rec.endRecording().toImage(cw.round(), ch.round());
    if (_crop.length >= maxCropEntries) _crop.clear();
    _crop[key] = out;
    return out;
  }

  /// LUT 64-slice via [loader] (biasanya bundled). Null = gagal.
  Future<ui.Image> lut(String asset, AssetImageLoader loader) async {
    final hit = _lut[asset];
    if (hit != null) return hit;
    final img = await loader.load(asset);
    if (img == null) throw StateError('lut $asset');
    _lut[asset] = img;
    return img;
  }

  /// Dummy putih 8x8 untuk sampler LUT saat filter tanpa LUT.
  Future<ui.Image> blank() async {
    final b = _blank;
    if (b != null) return b;
    final rec = ui.PictureRecorder();
    ui.Canvas(rec).drawRect(const ui.Rect.fromLTWH(0, 0, 8, 8),
        ui.Paint()..color = const ui.Color(0xFFFFFFFF));
    final img = await rec.endRecording().toImage(8, 8);
    _blank = img;
    return img;
  }

  void clear() {
    for (final v in _full.values) {
      v.dispose();
    }
    _full.clear();
    _crop.clear();
    _lut.clear();
    _blank = null;
  }
}
