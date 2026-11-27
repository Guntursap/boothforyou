import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/catalogue/models.dart';
import '../../core/theme/app_tokens.dart';

/// Active-event card + bottom sheet, mirroring `event_promo.dart`.
/// "Lihat koleksinya" jumps to the template grid; "Nanti saja" dismisses.
class EventPromoCard extends StatelessWidget {
  final BoothEvent event;
  const EventPromoCard({super.key, required this.event});

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    return InkWell(
      borderRadius: BorderRadius.circular(AppTokens.radiusCard),
      // Like the original: straight to the seasonal picker grid.
      onTap: () => context.push('/new'),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: _heroThumb(context),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.titleIn(lang),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    event.subtitleIn(lang),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right,
                color: Theme.of(context).colorScheme.primary),
          ],
        ),
      ),
    );
  }

  Widget _fallbackThumb(BuildContext context) => Container(
        width: 64,
        height: 64,
        color: Theme.of(context).colorScheme.surfaceContainer,
        child: Icon(Icons.celebration_outlined,
            color: Theme.of(context).colorScheme.primary),
      );

  Widget _heroThumb(BuildContext context) {
    if (event.hero.isEmpty) return _fallbackThumb(context);
    return Image.asset(
      event.hero,
      width: 64,
      height: 64,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) =>
          _fallbackThumb(context),
    );
  }
}
