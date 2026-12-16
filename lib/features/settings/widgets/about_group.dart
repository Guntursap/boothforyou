import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/update/update_controller.dart';
import '../../../core/update/update_error_text.dart';
import '../../../core/update/update_page.dart';
import '../../../data/providers/app_providers.dart';
import '../../../l10n/strings.dart';
import '../settings_io.dart';
import 'basic_rows.dart';
import 'settings_group.dart';

/// Grup TENTANG: storage, cache, update (Android + repo diatur), versi,
/// share, about.
class SettingsAboutGroup extends ConsumerWidget {
  const SettingsAboutGroup({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canUpdate = ref.watch(appUpdateSupportedProvider);
    final update = canUpdate ? ref.watch(appUpdateControllerProvider) : null;
    return SettingsGroup(
      title: 'TENTANG',
      children: [
        FutureBuilder<String>(
          future: storageUsedLabel(),
          builder: (_, snap) => SettingsValueRow(
            icon: Icons.storage_outlined,
            title: tr(context, 'storageUsed'),
            value: snap.data ?? '…',
          ),
        ),
        SettingsNavRow(
          icon: Icons.cleaning_services_outlined,
          title: tr(context, 'clearCache'),
          onTap: () async {
            await clearTempCache();
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(tr(context, 'cacheCleared'))));
            }
          },
        ),
        if (update != null)
          SettingsNavRow(
            icon: Icons.system_update_outlined,
            title: tr(context, 'updateTitle'),
            subtitle: _updateSubtitle(context, update),
            onTap: () => openUpdatePage(context, auto: false),
          ),
        FutureBuilder<String>(
          future: appVersionLabel(),
          builder: (_, snap) => SettingsValueRow(
            icon: Icons.info_outline,
            title: tr(context, 'versionLabel'),
            value: snap.data ?? '',
          ),
        ),
        SettingsNavRow(
          icon: Icons.share_outlined,
          title: tr(context, 'shareApp'),
          onTap: () => SharePlus.instance.share(
            ShareParams(
              text: settingsShareUrl(ref.watch(envProvider).appUpdateRepo),
            ),
          ),
        ),
        SettingsNavRow(
          icon: Icons.info_outlined,
          title: tr(context, 'about'),
          onTap: () async {
            final version = await appVersionLabel();
            if (!context.mounted) return;
            showAboutDialog(
              context: context,
              applicationName: 'BoothForYou',
              applicationVersion: version,
              applicationLegalese: '© 2026 BoothForYou',
            );
          },
        ),
      ],
    );
  }

  String _updateSubtitle(BuildContext context, UpdateState state) {
    final release = state.release;
    return switch (state.phase) {
      UpdatePhase.downloading => tr(context, 'updateDownloading')
          .replaceAll('{percent}', '${state.percent}'),
      UpdatePhase.checking => tr(context, 'updateChecking'),
      UpdatePhase.ready ||
      UpdatePhase.installing =>
        tr(context, 'updateInstall'),
      UpdatePhase.installed => tr(context, 'updateInstalled'),
      UpdatePhase.found =>
        release?.versionName ?? tr(context, 'updateAvailable'),
      UpdatePhase.upToDate => tr(context, 'updateUpToDate'),
      UpdatePhase.failed => updateErrorText(context, state.error),
      UpdatePhase.idle => tr(context, 'updateCheck'),
    };
  }
}
