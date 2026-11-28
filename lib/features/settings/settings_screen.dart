import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/providers/app_providers.dart';
import '../../l10n/strings.dart';

/// Settings: UMUM (language), EKSPOR (format/size presets mirroring the
/// original sheets), TENTANG (storage, cache, version, rate, share,
/// privacy, terms, about).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const _storeUrl =
      'https://play.google.com/store/apps/details?id=com.boothforyou.app';
  static const _privacyUrl =
      'https://anggastudio.dev/privacy/jembooth';
  static const _termsUrl =
      'https://play.google.com/intl/en/about/play-terms/';

  static const _sizeLabels = {
    'medsos': 'sizeMedsos',
    'full': 'sizeFull',
    'strip': 'sizeStrip',
    'photo': 'sizePhoto',
  };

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
          _Group(
            title: 'UMUM',
            children: [
              ListTile(
                leading: Icon(Icons.language_outlined,
                    color: Theme.of(context).colorScheme.primary),
                title: Text(tr(context, 'language')),
                subtitle: Text(
                  code == 'system'
                      ? tr(context, 'followSystem')
                      : (languageNames[code]?.$1 ?? code),
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                trailing: Icon(Icons.chevron_right),
                onTap: () =>
                    context.push('/settings/language'),
              ),
              ListTile(
                leading: Icon(Icons.brightness_6_outlined,
                    color: Theme.of(context).colorScheme.primary),
                title: Text(tr(context, 'themeTitle')),
                subtitle: Text(
                  tr(
                      context,
                      {
                            'system': 'themeSystem',
                            'light': 'themeLight',
                            'dark': 'themeDark',
                          }[ref.watch(themeModeProvider)] ??
                          'themeDark'),
                  style: TextStyle(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurfaceVariant),
                ),
                trailing: Icon(Icons.chevron_right),
                onTap: () => _pickTheme(context, ref),
              ),
            ],
          ),
          SizedBox(height: 16),
          _Group(
            title: 'EKSPOR',
            children: [
              ListTile(
                leading: Icon(Icons.image_outlined,
                    color: Theme.of(context).colorScheme.primary),
                title: Text(tr(context, 'formatTitle')),
                subtitle: Text(
                  format.toUpperCase(),
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface),
                ),
                trailing: Icon(Icons.chevron_right),
                onTap: () => _pickFormat(context, ref, format),
              ),
              ListTile(
                leading: Icon(Icons.photo_size_select_large_outlined,
                    color: Theme.of(context).colorScheme.primary),
                title: Text(tr(context, 'sizeTitle')),
                subtitle: Text(
                  tr(context, _sizeLabels[sizeId] ?? 'sizeMedsos'),
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface),
                ),
                trailing: Icon(Icons.chevron_right),
                onTap: () => _pickSize(context, ref, sizeId),
              ),
            ],
          ),
          SizedBox(height: 16),
          _Group(
            title: 'TENTANG',
            children: [
              FutureBuilder<String>(
                future: _storageUsed(),
                builder: (_, snap) => ListTile(
                  leading: Icon(
                      Icons.storage_outlined,
                      color: Theme.of(context).colorScheme.primary),
                  title: Text(tr(context, 'storageUsed')),
                  trailing: Text(
                    snap.data ?? '…',
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ),
              ),
              ListTile(
                leading: Icon(
                    Icons.cleaning_services_outlined,
                    color: Theme.of(context).colorScheme.primary),
                title: Text(tr(context, 'clearCache')),
                onTap: () async {
                  await _clearCache();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(
                            content: Text(
                                tr(context, 'cacheCleared'))));
                  }
                },
              ),
              FutureBuilder<String>(
                future: _version(),
                builder: (_, snap) => ListTile(
                  leading: Icon(Icons.info_outline,
                      color: Theme.of(context).colorScheme.primary),
                  title: Text(tr(context, 'versionLabel')),
                  trailing: Text(
                    snap.data ?? '',
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ),
              ),
              ListTile(
                leading: Icon(Icons.star_outline,
                    color: Theme.of(context).colorScheme.primary),
                title: Text(tr(context, 'rateApp')),
                onTap: () async {
                  try {
                    final review = InAppReview.instance;
                    if (await review.isAvailable()) {
                      await review.requestReview();
                    }
                  } catch (_) {}
                },
              ),
              ListTile(
                leading: Icon(Icons.share_outlined,
                    color: Theme.of(context).colorScheme.primary),
                title: Text(tr(context, 'shareApp')),
                onTap: () => SharePlus.instance.share(
                    ShareParams(text: _storeUrl)),
              ),
              ListTile(
                leading: Icon(
                    Icons.privacy_tip_outlined,
                    color: Theme.of(context).colorScheme.primary),
                title: Text(tr(context, 'privacyPolicy')),
                onTap: () => _open(_privacyUrl),
              ),
              ListTile(
                leading: Icon(
                    Icons.description_outlined,
                    color: Theme.of(context).colorScheme.primary),
                title: Text(tr(context, 'termsOfUse')),
                onTap: () => _open(_termsUrl),
              ),
              ListTile(
                leading: Icon(Icons.info_outlined,
                    color: Theme.of(context).colorScheme.primary),
                title: Text(tr(context, 'about')),
                onTap: () => showAboutDialog(
                   context: context,
                   applicationName: 'BoothForYou',
                   applicationVersion: '1.2.5',
                 ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _pickFormat(
      BuildContext context, WidgetRef ref, String current) {
    return showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _FormatOption(
              title: 'JPG',
              subtitle: tr(context, 'formatJpgDesc'),
              selected: current == 'jpg',
              onTap: () async {
                await ref
                    .read(prefsServiceProvider)
                    .setExportFormat('jpg');
                ref
                    .read(exportFormatProvider.notifier)
                    .value = 'jpg';
                if (context.mounted) Navigator.pop(context);
              },
            ),
            _FormatOption(
              title: 'PNG',
              subtitle: tr(context, 'formatPngDesc'),
              selected: current == 'png',
              onTap: () async {
                await ref
                    .read(prefsServiceProvider)
                    .setExportFormat('png');
                ref
                    .read(exportFormatProvider.notifier)
                    .value = 'png';
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickSize(
      BuildContext context, WidgetRef ref, String current) {
    const options = [
      ('medsos', 'sizeMedsos', null),
      ('full', 'sizeFull', null),
      ('strip', 'sizeStrip', 'sizeStripSub'),
      ('photo', 'sizePhoto', 'sizePhotoSub'),
    ];
    return showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (id, label, sub) in options)
              _FormatOption(
                title: tr(context, label),
                subtitle:
                    sub == null ? null : tr(context, sub),
                selected: current == id,
                onTap: () async {
                  await ref
                      .read(prefsServiceProvider)
                      .setExportSize(id);
                  ref.read(exportSizeProvider.notifier).value =
                      id;
                  if (context.mounted) Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickTheme(
      BuildContext context, WidgetRef ref) {
    final current = ref.watch(themeModeProvider);
    const options = [
      ('system', 'themeSystem'),
      ('light', 'themeLight'),
      ('dark', 'themeDark'),
    ];
    return showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (id, label) in options)
              ListTile(
                title: Text(
                  tr(context, label),
                  style: TextStyle(
                    color: current == id
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.onSurface,
                    fontWeight: current == id
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
                trailing: current == id
                    ? Icon(Icons.check_circle,
                        color:
                            Theme.of(context).colorScheme.primary)
                    : Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              width: 2),
                        ),
                      ),
                onTap: () async {
                  await ref
                      .read(prefsServiceProvider)
                      .setThemeMode(id);
                  ref.read(themeModeProvider.notifier).value =
                      id;
                  if (context.mounted) Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }

  static Future<void> _open(String url) async {
    final uri = Uri.parse(url);
    try {
      await launchUrl(uri,
          mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  static Future<String> _version() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return '${info.version} (${info.buildNumber})';
    } catch (_) {
      return '';
    }
  }

  static Future<int> _dirBytes(Directory dir) async {
    var total = 0;
    try {
      await for (final e in dir.list(recursive: true)) {
        if (e is File) total += await e.length();
      }
    } catch (_) {}
    return total;
  }

  static Future<String> _storageUsed() async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      var total = await _dirBytes(docs);
      try {
        total += await _dirBytes(Directory(
            '${docs.parent.path}/databases'));
      } catch (_) {}
      try {
        total +=
            await _dirBytes(await getTemporaryDirectory());
      } catch (_) {}
      if (total < 1024) return '$total B';
      if (total < 1024 * 1024) {
        return '${(total / 1024).toStringAsFixed(1)} KB';
      }
      return '${(total / (1024 * 1024)).toStringAsFixed(1)} MB';
    } catch (_) {
      return '';
    }
  }

  static Future<void> _clearCache() async {
    try {
      final dir = await getTemporaryDirectory();
      await for (final e in dir.list()) {
        try {
          await e.delete(recursive: true);
        } catch (_) {}
      }
    } catch (_) {}
  }
}

class _FormatOption extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _FormatOption({
    required this.title,
    this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color:
                selected ? Theme.of(context).colorScheme.surfaceContainerHighest : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: selected
                ? Border.all(
                    color: Theme.of(context).colorScheme.primary, width: 1.5)
                : Border.all(color: Theme.of(context).colorScheme.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: selected
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.onSurface,
                ),
              ),
              if (subtitle != null) ...[
                SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: 13,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _Group({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 12, bottom: 8),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              letterSpacing: 1.2,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    );
  }
}
