import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/image/photo_source.dart';
import '../../../core/render/photo_adjust.dart';
import '../../../widgets/template_canvas.dart';
import '../editor_controller.dart';

/// Canvas viewport: fits the template into the free space (minus the
/// Play-measured breathing room), centers it, and owns the export
/// [RepaintBoundary].
class EditorCanvasArea extends StatelessWidget {
  final EditorController controller;
  final GlobalKey boundaryKey;

  /// Committed slot framing, from the controller (project restore + Reset).
  final void Function(int slot, SlotCrop crop)? onCropChanged;
  final bool exporting;
  final String catalogBase;

  const EditorCanvasArea({
    super.key,
    required this.controller,
    required this.boundaryKey,
    this.onCropChanged,
    required this.exporting,
    required this.catalogBase,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, viewport) {
        // Play parity: canvas fits viewport minus breathing room
        // (horizontal 20px, vertical 26px each side; measured:
        // Duo/Bingkai 219x438 in 494, Duo/Layout 295x591 in 652,
        // Wide/Layout 436x145 in 480x652, all centered).
        final preview = controller.layout;
        final vpw = viewport.maxWidth - 40;
        final vph = viewport.maxHeight.isFinite
            ? viewport.maxHeight - 52
            : double.infinity;
        var s = vph / preview.canvasH;
        s = math.min(s, vpw / preview.canvasW);
        s = s.clamp(0.05, 4.0);
        return SingleChildScrollView(
          padding: EdgeInsets.zero,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: viewport.maxHeight.isFinite
                  ? viewport.maxHeight
                  : 0.0,
            ),
            child: Center(
              child: RepaintBoundary(
                key: boundaryKey,
                child: TemplateCanvas(
                  hideChrome: exporting,
                  layout: preview,
                  skin: controller.skin,
                  filters: [
                    for (var i = 0; i < preview.slots.length; i++)
                      controller.slotFilter(i),
                  ],
                  adjusts: [
                    for (var i = 0; i < preview.slots.length; i++)
                      controller.slotAdjust(i),
                  ],
                  mirrored: [
                    for (var i = 0; i < preview.slots.length; i++)
                      controller.slotMirrored(i),
                  ],
                  initialCrops: [
                    for (var i = 0; i < preview.slots.length; i++)
                      controller.slotCrop(i),
                  ],
                  onCropChanged: onCropChanged,
                  photos: [
                    for (final f in controller.photos)
                      f == null ? null : PhotoSource.file(f),
                  ],
                  selectedSlot: controller.selected,
                  captionText: controller.captionText(
                    DateTime.now(),
                    locale: Localizations.localeOf(context).languageCode,
                  ),
                  backgroundOverride: controller.backgroundOverride,
                  captionColor: controller.captionColor,
                  catalogBase: catalogBase,
                  onSlotTap: controller.selectSlot,
                  displayWidth: preview.canvasW * s,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
