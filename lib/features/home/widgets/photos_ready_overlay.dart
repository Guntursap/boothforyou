import 'package:material_ui/material_ui.dart';

import '../../../core/image/photo_source.dart';

/// Penutup tile selagi foto dimuat.
class TileLoading extends StatelessWidget {
  const TileLoading({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainer,
        child: const Center(child: CircularProgressIndicator()),
      );
}

/// Menutup [builder] dengan [TileLoading] sampai setiap foto non-null
/// melapor siap lewat callback yang diberikan ke builder.
class PhotosReadyOverlay extends StatefulWidget {
  final List<PhotoSource?> photos;
  final Widget Function(void Function(int slot) onReady) builder;

  const PhotosReadyOverlay(
      {super.key, required this.photos, required this.builder});

  @override
  State<PhotosReadyOverlay> createState() => _PhotosReadyOverlayState();
}

class _PhotosReadyOverlayState extends State<PhotosReadyOverlay> {
  final _ready = <int>{};
  String _keys = '';

  @override
  void initState() {
    super.initState();
    _keys = _photoKeys(widget.photos);
  }

  @override
  void didUpdateWidget(PhotosReadyOverlay old) {
    super.didUpdateWidget(old);
    final keys = _photoKeys(widget.photos);
    if (keys == _keys) return;
    _keys = keys;
    _ready.clear();
  }

  /// Foto yang sama (path + versi berkas) tidak perlu ditunggu lagi.
  static String _photoKeys(List<PhotoSource?> photos) =>
      [for (final p in photos) p?.key].join('\n');

  void _markReady(int slot) {
    if (_ready.add(slot)) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final child = widget.builder(_markReady);
    final waiting =
        widget.photos.whereType<PhotoSource>().length > _ready.length;
    return waiting
        ? Stack(fit: StackFit.expand, children: [child, const TileLoading()])
        : child;
  }
}
