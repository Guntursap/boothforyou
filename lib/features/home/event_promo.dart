import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../core/catalogue/models.dart';
import '../../data/services/preferences_service.dart';
import '../../l10n/strings.dart';

/// Active-event promo bottom sheet mirroring the original:
/// handle, title, body, "Lihat koleksinya" (jumps to /new),
/// "Nanti saja" dismisses. Shown once per event id.
Future<void> maybeShowEventPromo(
  BuildContext context,
  BoothEvent event,
  PreferencesService prefs,
) async {
  if (prefs.seenPromos.contains(event.id)) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              event.titleIn(Localizations.localeOf(context).languageCode),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(event.bodyIn(Localizations.localeOf(context).languageCode)),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  prefs.markPromoSeen(event.id);
                  Navigator.pop(context);
                  context.push('/new');
                },
                child: Text(tr(context, 'seeCollection')),
              ),
            ),
            Center(
              child: TextButton(
                onPressed: () {
                  prefs.markPromoSeen(event.id);
                  Navigator.pop(context);
                },
                child: Text(tr(context, 'later')),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
