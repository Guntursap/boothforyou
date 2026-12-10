import 'package:material_ui/material_ui.dart';

import '../../core/catalogue/models.dart';
import '../../core/filter/lut_filter.dart';
import '../../core/image/photo_source.dart';
import '../../core/render/photo_adjust.dart';

/// Live pan/zoom for one slot, committed to [SlotCrop] on gesture end.
class LiveSlotGesture {
  final SlotCrop base;
  Offset acc;
  double factor;

  LiveSlotGesture(this.base)
      : acc = Offset.zero,
        factor = 1;
}

/// Per-slot crop state plus the in-flight gesture.
///
/// Owns only slot-crop data; callers rebuild when they mutate it.
class SlotGestureStore {
  final Map<int, SlotCrop> _crops = {};
  final Map<int, LiveSlotGesture> _live = {};

  SlotCrop cropOf(int i) => _crops[i] ?? const SlotCrop();

  LiveSlotGesture? liveOf(int i) => _live[i];

  /// Overrides a slot's committed crop (project restore, reset).
  void set(int i, SlotCrop crop) {
    _crops[i] = crop;
    _live.remove(i);
  }

  /// Drops a slot's committed crop and any in-flight gesture.
  void clear(int i) {
    _crops.remove(i);
    _live.remove(i);
  }

  void start(int i) {
    _live[i] = LiveSlotGesture(cropOf(i));
  }

  void update(int i, ScaleUpdateDetails d) {
    final live = _live[i];
    if (live == null) return;
    live.factor = d.scale.clamp(0.5, 4.0).toDouble();
    live.acc += d.focalPointDelta;
  }

  void end(int i, double slotW, double slotH) {
    final live = _live.remove(i);
    if (live == null) return;
    _crops[i] = SlotCrop(
      scale: (live.base.scale * live.factor).clamp(1.0, 4.0).toDouble(),
      dx: live.base.dx + live.acc.dx / slotW,
      dy: live.base.dy + live.acc.dy / slotH,
    );
  }
}

/// Photo content for one filled slot: LUT filter, adjustments, crop,
/// mirror, and the in-flight pan/zoom transform.
Widget buildPhotoContent({
  required PhotoSource photo,
  required FilterDef filter,
  required PhotoAdjust adjust,
  required SlotCrop crop,
  required bool mirrored,
  required double width,
  required double height,
  LiveSlotGesture? live,
  int maxEdge = 2048,
  VoidCallback? onReady,
}) {
  Widget content = FilteredPhoto(
    photo: photo,
    filter: filter,
    adjust: adjust,
    crop: crop,
    width: width,
    height: height,
    maxEdge: maxEdge,
    onReady: onReady,
  );
  if (mirrored) {
    content = Transform(
      transform: Matrix4.identity()..scaleByDouble(-1.0, 1.0, 1.0, 1.0),
      alignment: Alignment.center,
      child: content,
    );
  }
  if (live != null) {
    content = Transform(
      transform: Matrix4.identity()
        ..translateByDouble(live.acc.dx, live.acc.dy, 0, 1)
        ..scaleByDouble(live.factor, live.factor, 1, 1),
      alignment: Alignment.center,
      child: content,
    );
  }
  return content;
}
