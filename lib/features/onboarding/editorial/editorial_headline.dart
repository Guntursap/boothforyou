import 'package:material_ui/material_ui.dart';


/// Headline editorial: satu [Text] per baris, baris mulai [accentFrom]
/// memakai [accent]. Baris yang terlalu lebar mengecil (FittedBox) supaya
/// terjemahan panjang tetap satu baris.
class EditorialHeadline extends StatelessWidget {
  final List<String> lines;
  final int accentFrom;
  final Color accent;
  final double fontSize;
  final TextAlign align;

  const EditorialHeadline({
    super.key,
    required this.lines,
    required this.accent,
    required this.fontSize,
    this.accentFrom = 0,
    this.align = TextAlign.left,
  });

  @override
  Widget build(BuildContext context) {
    final cross = switch (align) {
      TextAlign.center => CrossAxisAlignment.center,
      TextAlign.right => CrossAxisAlignment.end,
      _ => CrossAxisAlignment.start,
    };
    return Column(
      crossAxisAlignment: cross,
      children: [
        for (var i = 0; i < lines.length; i++)
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: switch (align) {
                TextAlign.center => Alignment.center,
                TextAlign.right => Alignment.centerRight,
                _ => Alignment.centerLeft,
              },
              child: Text(
                lines[i],
                maxLines: 1,
                style: TextStyle(
                  fontSize: fontSize,
                  height: 0.98,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1.5,
                  color: i >= accentFrom
                      ? accent
                      : Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
