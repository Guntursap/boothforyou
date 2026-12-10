import 'package:material_ui/material_ui.dart';

import '../../../l10n/strings.dart';
import 'common/toggle_row.dart';

/// Teks panel: show toggle, date-source toggle, custom-text field.
/// Template align/uppercase stay as authored.
class CaptionPanel extends StatelessWidget {
  final bool show;
  final bool useDate;
  final TextEditingController controller;
  final void Function(bool) onShowChanged;
  final void Function(bool) onUseDateChanged;
  final VoidCallback onTextChanged;

  const CaptionPanel({
    super.key,
    required this.show,
    required this.useDate,
    required this.controller,
    required this.onShowChanged,
    required this.onUseDateChanged,
    required this.onTextChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      children: [
        Text(
          tr(context, 'captionTitle'),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        ToggleRow(
          label: tr(context, 'showText'),
          value: show,
          onChanged: onShowChanged,
        ),
        if (show) ...[
          ToggleRow(
            label: tr(context, 'useDate'),
            value: useDate,
            onChanged: onUseDateChanged,
          ),
          const SizedBox(height: 4),
          TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: tr(context, 'customTextHint'),
              filled: true,
              fillColor: Theme.of(context)
                  .colorScheme
                  .surfaceContainerHighest,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 12),
            ),
            onChanged: (_) => onTextChanged(),
          ),
        ],
      ],
    );
  }
}
