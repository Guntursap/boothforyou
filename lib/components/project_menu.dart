import 'package:material_ui/material_ui.dart';

/// One row in the project tile menu sheet.
class ProjectMenuItem {
  final IconData icon;
  final String label;
  final String value;
  final bool danger;

  const ProjectMenuItem({
    required this.icon,
    required this.label,
    required this.value,
    this.danger = false,
  });
}

/// Bottom sheet: title + menu rows. Returns the picked value or null.
Future<String?> showProjectMenuSheet(
  BuildContext context, {
  required String title,
  required List<ProjectMenuItem> items,
}) {
  return showModalBottomSheet<String>(
    context: context,
    builder: (_) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w600),
            ),
          ),
          for (final item in items) _ProjectMenuRow(item: item),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

class _ProjectMenuRow extends StatelessWidget {
  final ProjectMenuItem item;

  const _ProjectMenuRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final color = item.danger
        ? Theme.of(context).colorScheme.error
        : Theme.of(context).colorScheme.onSurface;
    return InkWell(
      onTap: () => Navigator.pop(context, item.value),
      child: Padding(
        padding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            Icon(item.icon, color: color),
            const SizedBox(width: 16),
            Text(item.label,
                style: TextStyle(fontSize: 16, color: color)),
          ],
        ),
      ),
    );
  }
}
