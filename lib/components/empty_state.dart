import 'package:material_ui/material_ui.dart';

import '../widgets/ui/library_glowing_button.dart';

/// Generic empty state: illustration + title + subtitle + primary action.
/// Home passes the strip illustration; any feature can reuse it.
class EmptyState extends StatelessWidget {
  final Widget illustration;
  final String title;
  final String? subtitle;
  final String actionLabel;
  final VoidCallback onAction;

  const EmptyState({
    super.key,
    required this.illustration,
    required this.title,
    this.subtitle,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        illustration,
        const SizedBox(height: 24),
        Text(
          title,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          Text(
            subtitle!,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color:
                  Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: 24),
        SizedBox(
          width: 260,
          child: LibraryGlowingButton(label: actionLabel, onPressed: onAction),
        ),
      ],
    );
  }
}
