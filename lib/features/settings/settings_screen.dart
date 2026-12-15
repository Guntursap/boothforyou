import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/special/anniversary.dart';
import '../../data/providers/app_providers.dart';
import '../../l10n/strings.dart';
import 'settings_pickers.dart';
import 'widgets/about_group.dart';
import 'widgets/basic_rows.dart';
import 'widgets/settings_group.dart';

/// Settings: UMUM (language), EKSPOR (format/size presets mirroring the
/// original sheets), TENTANG (storage, cache, version, rate, share,
/// privacy, terms, about).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = ref.watch(localeCodeProvider);
    final format = ref.watch(exportFormatProvider);
    final sizeId = ref.watch(exportSizeProvider);
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'settings'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SettingsGroup(
            title: 'UMUM',
            children: [
              SettingsNavRow(
                icon: Icons.language_outlined,
                title: tr(context, 'language'),
                subtitle: code == 'system'
                    ? tr(context, 'followSystem')
                    : (languageNames[code]?.$1 ?? code),
                onTap: () => context.push('/settings/language'),
              ),
              SettingsNavRow(
                icon: Icons.brightness_6_outlined,
                title: tr(context, 'themeTitle'),
                subtitle: tr(
                  context,
                  const {
                        'system': 'themeSystem',
                        'light': 'themeLight',
                        'dark': 'themeDark',
                      }[ref.watch(themeModeProvider)] ??
                      'themeDark',
                ),
                onTap: () => pickThemeMode(context, ref),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SettingsGroup(
            title: 'SPESIAL',
            children: [
              SettingsNavRow(
                icon: Icons.auto_awesome_outlined,
                title: tr(context, 'specialMode'),
                subtitle:
                    '${ref.watch(catalogueProvider).asData?.value.skins.where((s) => isSkinLocked(s.id)).length ?? 0} ${tr(context, 'specialSkin')}',
                onTap: () => context.push('/settings/special'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SettingsGroup(
            title: 'EKSPOR',
            children: [
              SettingsNavRow(
                icon: Icons.image_outlined,
                title: tr(context, 'formatTitle'),
                subtitle: format.toUpperCase(),
                subtitleBold: true,
                onTap: () => pickExportFormat(context, ref, format),
              ),
              SettingsNavRow(
                icon: Icons.photo_size_select_large_outlined,
                title: tr(context, 'sizeTitle'),
                subtitle: tr(context, settingsSizeLabels[sizeId] ?? 'sizeMedsos'),
                subtitleBold: true,
                onTap: () => pickExportSize(context, ref, sizeId),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const SettingsAboutGroup(),
        ],
      ),
    );
  }
}
