import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';

/// Renders a [RepaintBoundary] to PNG, scaled so the longest edge equals
/// [maxEdge]. Free tier passes 1080; Pro passes the native canvas size.
class StripExporter {
  static Future<Uint8List?> capture(
    GlobalKey boundaryKey, {
    required int maxEdge,
  }) async {
    final boundary = boundaryKey.currentContext?.findRenderObject()
        as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final size = boundary.size;
    final longest = size.width > size.height ? size.width : size.height;
    final ratio = longest <= 0 ? 1.0 : maxEdge / longest;
    final image = await boundary.toImage(pixelRatio: ratio.clamp(0.5, 4.0));
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data?.buffer.asUint8List();
  }
}
