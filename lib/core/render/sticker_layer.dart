import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../catalogue/models.dart';
import '../image/image_loader.dart';
import 'sticker/sticker_assets.dart';
import 'sticker/sticker_scene.dart';

/// Sticker overlay for the canvas, mirroring `sticker_layout.dart`.
/// Shape stickers paint synchronously; asset webps load once and cache.
/// Placement is deterministic per skin+template (seeded PRNG): corner
/// zones with jitter, capped by `max`, sized within min/max fractions.
class StickerLayer extends StatefulWidget {
  final LayoutTemplate layout;
  final SkinDef skin;
  final double scale;
  final AssetImageLoader? loader;

  const StickerLayer({
    super.key,
    required this.layout,
    required this.skin,
    required this.scale,
    this.loader,
  });

  @override
  State<StickerLayer> createState() => _StickerLayerState();
}

class _StickerLayerState extends State<StickerLayer> {
  Map<String, ui.Image> _assets = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(StickerLayer old) {
    super.didUpdateWidget(old);
    if (old.skin != widget.skin ||
        old.layout != widget.layout ||
        old.loader != widget.loader) {
      _assets = {};
      _load();
    }
  }

  /// Loader default: bundled + skin unduhan dari cache lokal.
  AssetImageLoader _resolveLoader() =>
      widget.loader ?? const AppImageLoader();

  Future<void> _load() async {
    final loader = _resolveLoader();
    final paths = resolveStickerAssets(widget.skin);
    if (paths.isEmpty) {
      if (mounted) setState(() => _assets = {});
      return;
    }
    final loaded = <String, ui.Image>{};
    for (final p in paths) {
      try {
        final img = await loader.load(p);
        if (img == null) continue;
        loaded[p] = img;
      } catch (_) {
        // Asset hilang/rusak: lewati sticker ini.
      }
    }
    if (mounted) setState(() => _assets = loaded);
  }

  @override
  Widget build(BuildContext context) {
    return StickerScene(
      layout: widget.layout,
      skin: widget.skin,
      scale: widget.scale,
      assets: _assets,
    );
  }
}
