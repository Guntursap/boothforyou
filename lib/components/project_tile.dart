import 'package:material_ui/material_ui.dart';

import '../core/theme/app_tokens.dart';
import '../widgets/ui/press_scale.dart';

/// Vertical project card: preview + title + subtitle, optional "..." menu.
/// Preview is a caller-built widget (home passes the dressed
/// `TemplateCanvas`); the card only owns layout + menu overlay.
class ProjectTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget preview;
  final VoidCallback? onOpen;
  final VoidCallback? onMenu;

  const ProjectTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.preview,
    this.onOpen,
    this.onMenu,
  });

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: InkWell(
      borderRadius:
          BorderRadius.circular(AppTokens.radiusCard),
      onTap: onOpen,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius:
              BorderRadius.circular(AppTokens.radiusCard),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: preview,
                    ),
                  ),
                  if (onMenu != null)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: InkWell(
                        onTap: onMenu,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.black
                                .withValues(alpha: 0.35),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.more_horiz,
                              size: 18, color: Colors.white),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Icon(Icons.image_outlined,
                    size: 14,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurfaceVariant),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      ),
    );
  }
}
