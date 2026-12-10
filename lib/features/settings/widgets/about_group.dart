import 'package:material_ui/material_ui.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:share_plus/share_plus.dart';

import '../../../l10n/strings.dart';
import '../settings_io.dart';
import 'basic_rows.dart';
import 'settings_group.dart';

/// Grup TENTANG: storage, cache, versi, rating, share, privasi, terms,
/// about.
class SettingsAboutGroup extends StatelessWidget {
  const SettingsAboutGroup({super.key});

  @override
  Widget build(BuildContext context) {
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
        FutureBuilder<String>(
          future: appVersionLabel(),
          builder: (_, snap) => SettingsValueRow(
            icon: Icons.info_outline,
            title: tr(context, 'versionLabel'),
            value: snap.data ?? '',
          ),
        ),
        SettingsNavRow(
          icon: Icons.star_outline,
          title: tr(context, 'rateApp'),
          onTap: () async {
            try {
              final review = InAppReview.instance;
              if (await review.isAvailable()) {
                await review.requestReview();
              }
            } catch (_) {}
          },
        ),
        SettingsNavRow(
          icon: Icons.share_outlined,
          title: tr(context, 'shareApp'),
          onTap: () => SharePlus.instance
              .share(ShareParams(text: settingsStoreUrl)),
        ),
        SettingsNavRow(
          icon: Icons.privacy_tip_outlined,
          title: tr(context, 'privacyPolicy'),
          onTap: () => openExternalUrl(settingsPrivacyUrl),
        ),
        SettingsNavRow(
          icon: Icons.description_outlined,
          title: tr(context, 'termsOfUse'),
          onTap: () => openExternalUrl(settingsTermsUrl),
        ),
        SettingsNavRow(
          icon: Icons.info_outlined,
          title: tr(context, 'about'),
          onTap: () => showAboutDialog(
            context: context,
            applicationName: 'BoothForYou',
            applicationVersion: '1.2.5',
          ),
        ),
      ],
    );
  }
}
