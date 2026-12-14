import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/app_providers.dart';
import '../../l10n/strings.dart';
import 'widgets/option_row.dart';

/// Key l10n untuk subjudul presets ukuran ekspor.
const Map<String, String> settingsSizeLabels = {
  'medsos': 'sizeMedsos',
  'full': 'sizeFull',
  'strip': 'sizeStrip',
  'photo': 'sizePhoto',
  'story': 'sizeStory',
  'light': 'sizeLight',
};

Future<void> pickExportFormat(
    BuildContext context, WidgetRef ref, String current) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (_) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SettingsOptionRow(
            title: 'JPG',
            subtitle: tr(context, 'formatJpgDesc'),
            selected: current == 'jpg',
            onTap: () async {
              await ref.read(prefsServiceProvider).setExportFormat('jpg');
              ref.read(exportFormatProvider.notifier).value = 'jpg';
              if (context.mounted) Navigator.pop(context);
            },
          ),
          SettingsOptionRow(
            title: 'PNG',
            subtitle: tr(context, 'formatPngDesc'),
            selected: current == 'png',
            onTap: () async {
              await ref.read(prefsServiceProvider).setExportFormat('png');
              ref.read(exportFormatProvider.notifier).value = 'png';
              if (context.mounted) Navigator.pop(context);
            },
          ),
          SettingsOptionRow(
            title: 'WEBP',
            subtitle: tr(context, 'formatWebpDesc'),
            selected: current == 'webp',
            onTap: () async {
              await ref.read(prefsServiceProvider).setExportFormat('webp');
              ref.read(exportFormatProvider.notifier).value = 'webp';
              if (context.mounted) Navigator.pop(context);
            },
          ),
        ],
      ),
    ),
  );
}

Future<void> pickExportSize(
    BuildContext context, WidgetRef ref, String current) {
  const options = [
    ('medsos', 'sizeMedsos', null),
    ('full', 'sizeFull', null),
    ('strip', 'sizeStrip', 'sizeStripSub'),
    ('photo', 'sizePhoto', 'sizePhotoSub'),
    ('story', 'sizeStory', null),
    ('light', 'sizeLight', null),
  ];
  return showModalBottomSheet<void>(
    context: context,
    builder: (_) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (id, label, sub) in options)
            SettingsOptionRow(
              title: tr(context, label),
              subtitle: sub == null ? null : tr(context, sub),
              selected: current == id,
              onTap: () async {
                await ref.read(prefsServiceProvider).setExportSize(id);
                ref.read(exportSizeProvider.notifier).value = id;
                if (context.mounted) Navigator.pop(context);
              },
            ),
        ],
      ),
    ),
  );
}

Future<void> pickThemeMode(BuildContext context, WidgetRef ref) {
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
                  fontWeight:
                      current == id ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              trailing: current == id
                  ? Icon(Icons.check_circle,
                      color: Theme.of(context).colorScheme.primary)
                  : Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                            width: 2),
                      ),
                    ),
              onTap: () async {
                await ref.read(prefsServiceProvider).setThemeMode(id);
                ref.read(themeModeProvider.notifier).value = id;
                if (context.mounted) Navigator.pop(context);
              },
            ),
        ],
      ),
    ),
  );
}
