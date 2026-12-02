import 'package:flutter/material.dart';

import '../../core/catalogue/models.dart';
import '../../core/image/image_loader.dart';
import 'template_layers.dart';

/// Unified template thumbnail. Replaces `MiniStripThumb` + `TemplatePreview`.
///
/// - [StripThumbMode.schematic]: white paper, grey slots (circles stay
///   circular), grey caption bar. For grids, tiles, layout pickers.
/// - [StripThumbMode.dressed]: real background, dressed slot frames,
///   layered fills/overlays via [TemplateLayers], resolved caption.
///   For seasonal/event grids.
///
/// Height always derives from the template aspect
/// (`width * canvasH / canvasW`); pass `loader` to inject the image
/// source (tests, previews), else the catalogue default is used.
enum StripThumbMode { schematic, dressed }

class StripThumb extends StatelessWidget {
  final LayoutTemplate template;
  final double width;
  final StripThumbMode mode;
  final String catalogBase;
  final AssetImageLoader? loader;

  const StripThumb({
    super.key,
    required this.template,
    required this.width,
    this.mode = StripThumbMode.schematic,
    this.catalogBase = '',
    this.loader,
  });

  double get height => width * template.canvasH / template.canvasW;

  @override
  Widget build(BuildContext context) {
    final h = height;
    return SizedBox(
      width: width,
      height: h,
      child: switch (mode) {
        StripThumbMode.schematic =>
          CustomPaint(painter: _SchematicPainter(template)),
        StripThumbMode.dressed => Stack(
            children: [
              CustomPaint(
                size: Size(width, h),
                painter: _DressedPainter(
                    template,
                    width / template.canvasW,
                    h / template.canvasH,
                    Localizations.localeOf(context).languageCode),
              ),
              TemplateLayers(
                layout: template,
                sx: width / template.canvasW,
                sy: h / template.canvasH,
                catalogBase: catalogBase,
                loader: loader,
              ),
            ],
          ),
      },
    );
  }
}

class _SchematicPainter extends CustomPainter {
  final LayoutTemplate template;
  _SchematicPainter(this.template);

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / template.canvasW;
    final sy = size.height / template.canvasH;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Offset.zero & size, const Radius.circular(8)),
      Paint()..color = Colors.white,
    );
    final slotPaint = Paint()..color = const Color(0xFFEAEAEA);
    for (final s in template.slots) {
      final rect = Rect.fromLTWH(
          s.x * sx, s.y * sy, s.w * sx, s.h * sy);
      final r = s.displayRadius(sx).x;
      if (r * 2 >= rect.shortestSide - 0.5) {
        final d = rect.shortestSide;
        canvas.drawOval(
          Rect.fromCenter(
              center: rect.center, width: d, height: d),
          slotPaint,
        );
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(r)),
          slotPaint,
        );
      }
    }
    final cap = template.caption;
    if (cap != null) {
      // Grey placeholder bar, like the original schematic minis.
      final bw = cap.w * sx * 0.6;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            cap.x * sx + (cap.w * sx - bw) / 2,
            cap.y * sy,
            bw,
            (8 * sy).clamp(2.0, 6.0),
          ),
          const Radius.circular(3),
        ),
        slotPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SchematicPainter old) => false;
}

class _DressedPainter extends CustomPainter {
  final LayoutTemplate template;
  final double sx;
  final double sy;
  final String locale;

  _DressedPainter(this.template, this.sx, this.sy, this.locale);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
        Offset.zero & size, Paint()..color = parseHex(template.background));

    // Empty slot frames mirror the canvas rule: grey and borderless on
    // light backgrounds, cream frame on colored ones.
    final light =
        parseHex(template.background).computeLuminance() > 0.6;
    const cream = Color(0xFFF5E8D5);
    final border = (size.width * 0.012).clamp(2.0, 5.0);
    for (final s in template.slots) {
      final r = Rect.fromLTWH(
          s.x * sx, s.y * sy, s.w * sx, s.h * sy);
      final radius =
          Radius.circular(s.displayRadius(sx).x.clamp(1.0, size.width));
      if (!light) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, radius),
          Paint()..color = Colors.black.withValues(alpha: 0.28),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, radius),
          Paint()
            ..color = cream
            ..style = PaintingStyle.stroke
            ..strokeWidth = border,
        );
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, radius),
          Paint()..color = const Color(0xFFEAEAEA),
        );
      }
    }

    // Caption.
    final cap = template.caption;
    if (cap != null) {
      final tp = TextPainter(
        text: TextSpan(
          text: cap.resolve(DateTime.now(), locale: locale),
          style: TextStyle(
            fontSize: cap.fontSize * sx,
            letterSpacing: cap.letterSpacing * sx,
            fontWeight: FontWeight.w600,
            color: cap.useAccent
                ? parseHex(template.accent, Colors.black87)
                : Colors.black87,
          ),
        ),
        textAlign: switch (cap.align) {
          'left' => TextAlign.left,
          'right' => TextAlign.right,
          _ => TextAlign.center,
        },
        textDirection: TextDirection.ltr,
        maxLines: 2,
      )..layout(maxWidth: cap.w * sx);
      final dx = cap.x * sx +
          (cap.align == 'center'
              ? (cap.w * sx - tp.width) / 2
              : cap.align == 'right'
                  ? cap.w * sx - tp.width
                  : 0);
      final padX = cap.fontSize * sx * 0.9;
      final padY = cap.fontSize * sx * 0.35;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            dx - padX,
            cap.y * sy - padY,
            tp.width + padX * 2,
            tp.height + padY * 2,
          ),
          Radius.circular(tp.height),
        ),
        Paint()..color = Colors.white,
      );
      tp.paint(canvas, Offset(dx, cap.y * sy));
    }
  }

  @override
  bool shouldRepaint(covariant _DressedPainter old) => false;
}
