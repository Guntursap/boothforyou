import 'package:material_ui/material_ui.dart';

/// Label + orange switch row used by the Teks panel.
class ToggleRow extends StatelessWidget {
  final String label;
  final bool value;
  final void Function(bool) onChanged;

  const ToggleRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 15,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        Switch(
          value: value,
          activeThumbColor: const Color(0xFFF0A35E),
          activeTrackColor: const Color(0xFFF0A35E).withValues(alpha: 0.4),
          onChanged: onChanged,
        ),
      ],
    );
  }
}
