import 'package:material_ui/material_ui.dart';

/// Painter bar progress 6dp: track `outline`, isi `primary`, kilau halus
/// melintas saat unduhan aktif, atau kapsul bergeser saat indeterminate.
class UpdateProgressPainter extends CustomPainter {
  const UpdateProgressPainter({
    required this.fill,
    required this.pulse,
    required this.indeterminate,
    required this.showSheen,
    required this.trackColor,
    required this.fillColor,
    required this.sheenColor,
  });

  final double fill;
  final double pulse;
  final bool indeterminate;
  final bool showSheen;
  final Color trackColor;
  final Color fillColor;
  final Color sheenColor;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(size.height / 2);
    final track = RRect.fromRectAndRadius(Offset.zero & size, r);
    canvas.clipRRect(track);
    canvas.drawRect(Offset.zero & size, Paint()..color = trackColor);

    if (indeterminate) {
      final w = size.width * 0.35;
      final t = Curves.easeInOutCubic.transform(pulse);
      final left = -w + (size.width + w) * t;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(left, 0, w, size.height), r),
        Paint()..color = fillColor,
      );
      return;
    }

    final filledW = size.width * fill.clamp(0.0, 1.0);
    if (filledW <= 0) return;
    final fillRect = Rect.fromLTWH(0, 0, filledW, size.height);
    canvas.drawRect(fillRect, Paint()..color = fillColor);

    if (showSheen) {
      final bandW = (filledW * 0.45).clamp(48.0, 140.0);
      final left = -bandW + (filledW + bandW) * pulse;
      final sheenRect = Rect.fromLTWH(left, 0, bandW, size.height);
      final paint = Paint()
        ..shader = LinearGradient(
          colors: [
            sheenColor.withValues(alpha: 0),
            sheenColor.withValues(alpha: 0.28),
            sheenColor.withValues(alpha: 0),
          ],
        ).createShader(sheenRect);
      canvas.save();
      canvas.clipRect(fillRect);
      canvas.drawRect(sheenRect, paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(UpdateProgressPainter old) =>
      fill != old.fill ||
      pulse != old.pulse ||
      indeterminate != old.indeterminate ||
      showSheen != old.showSheen ||
      trackColor != old.trackColor ||
      fillColor != old.fillColor;
}
