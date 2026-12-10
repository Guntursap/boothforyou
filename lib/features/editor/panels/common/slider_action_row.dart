import 'package:material_ui/material_ui.dart';

/// Slider + optional leading label and trailing action buttons.
///
/// Shared by Filter (intensity) and Atur (per-tool value) so the row
/// geometry stays identical between panels.
class SliderActionRow extends StatelessWidget {
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final Widget? leading;
  final List<Widget> actions;
  final EdgeInsetsGeometry padding;

  const SliderActionRow({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.leading,
    this.actions = const [],
    this.padding = const EdgeInsets.fromLTRB(16, 0, 8, 8),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          ?leading,
          Expanded(
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              onChanged: onChanged,
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}
