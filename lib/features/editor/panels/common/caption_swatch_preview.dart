import 'package:material_ui/material_ui.dart';

/// Pill preview for the "Warna tanggal" row: plate-coloured pill with the
/// applied date colour, measured on the original panel.
class CaptionSwatchPreview extends StatelessWidget {
  final String text;
  final Color? color;

  /// Skin plate colour (pill background); null = white.
  final Color? plateColor;

  const CaptionSwatchPreview({
    super.key,
    required this.text,
    required this.color,
    this.plateColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: plateColor ?? Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.5,
          color: color,
        ),
      ),
    );
  }
}
