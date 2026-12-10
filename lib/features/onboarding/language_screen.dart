import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_tokens.dart';
import '../../data/providers/app_providers.dart';
import '../../l10n/strings.dart';

/// Language picker. First-run mode gates /welcome behind it; settings mode
/// (via /settings/language) just pops back. All 15 locales are live, plus
/// a follow-system row mirroring the original.
class LanguageScreen extends ConsumerStatefulWidget {
  final bool settingsMode;
  const LanguageScreen({super.key, this.settingsMode = false});

  @override
  ConsumerState<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends ConsumerState<LanguageScreen> {
  Future<void> _pick(String id) async {
    ref.read(rawLocaleProvider.notifier).value = id;
    ref.read(localeCodeProvider.notifier).value =
        resolveLocale(id);
    await ref.read(prefsServiceProvider).setLanguage(id);
  }

  @override
  Widget build(BuildContext context) {
    final code = ref.watch(localeCodeProvider);
    final raw = ref.watch(rawLocaleProvider);
    final systemCode = resolveLocale('system');
    final systemName =
        languageNames[systemCode] ?? ('', systemCode);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.pad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(context, 'langTitle'),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              SizedBox(height: 8),
              Text(
                tr(context, 'langSubtitle'),
                style: TextStyle(
                  fontSize: 16,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              SizedBox(height: 20),
              Expanded(
                child: ListView.separated(
                  itemCount: appLocales.length + 1,
                  separatorBuilder: (_, _) =>
                      SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    if (i == 0) {
                      return _row(
                        title: tr(context, 'followSystem'),
                        subtitle: systemName.$1.isEmpty
                            ? systemName.$2
                            : '${systemName.$1} · ${systemName.$2}',
                        selected: raw == 'system',
                        onTap: () => _pick('system'),
                      );
                    }
                    final id = appLocales[i - 1];
                    final names = languageNames[id]!;
                    return _row(
                      title: names.$1,
                      subtitle: names.$2,
                      selected: id == code && raw != 'system',
                      onTap: () => _pick(id),
                    );
                  },
                ),
              ),
              SizedBox(height: 12),
              FilledButton(
                onPressed: () async {
                  if (widget.settingsMode) {
                    context.pop();
                    return;
                  }
                  await ref
                      .read(prefsServiceProvider)
                      .setLanguageChosen();
                  ref
                      .read(languageChosenProvider.notifier)
                      .value = true;
                  if (context.mounted) context.go('/welcome');
                },
                child: Text(tr(context, 'lanjut')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row({
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected
              ? Theme.of(context).colorScheme.surfaceContainerHighest
              : Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(12),
          border: selected
              ? Border.all(
                  color: Theme.of(context).colorScheme.primary, width: 1.5)
              : null,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_circle,
                  color: Theme.of(context).colorScheme.primary, size: 28)
            else
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      width: 2),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
