import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/catalogue/catalogue_repository.dart';
import '../../../core/catalogue/models.dart';
import '../../../core/env/app_env.dart';
import '../../../core/special/anniversary.dart';
import '../../../data/providers/app_providers.dart';
import '../../../data/repositories/project_repository.dart';
import '../../../l10n/strings.dart';
import '../../../widgets/ui/press_scale.dart';
import '../../settings/special_lock_sheet.dart';
import '../panels/common/panel_badges.dart';
import 'picker_preview.dart';

/// Kartu picker template: preview + judul + jumlah foto. Tap membuat
/// proyek baru lalu membuka editor.
class PickerCard extends ConsumerWidget {
  final LayoutTemplate template;
  final Catalogue catalogue;
  final AppEnv env;

  /// Skin untuk kartu dressed (preset); null → skema StripThumb.
  final SkinDef? skin;

  final bool dressed;

  /// Kartu preset menampilkan nama skin, bukan Classic Strip.
  final String? titleOverride;

  const PickerCard({
    super.key,
    required this.template,
    required this.catalogue,
    required this.env,
    required this.skin,
    this.dressed = true,
    this.titleOverride,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = titleOverride ?? template.name;
    final locked = specialLocked(
          pin: ref.watch(specialPinProvider),
          unlocked: ref.watch(specialUnlockedProvider),
        ) &&
        isTemplateLocked(template.id);
    return PressScale(
      child: InkWell(
        onTap: () async {
          if (locked) {
            await showSpecialLockSheet(context, ref);
            return;
          }
          final repo = ref.read(projectsProvider.notifier);
        final now = DateTime.now();
        final day = now.day.toString().padLeft(2, '0');
        final month = now.month.toString().padLeft(2, '0');
        final p = await repo.create(
          name:
              '${tr(context, 'untitled').replaceAll(' {n}', '').replaceAll('{n}', '')} $day/$month/${now.year}',
          templateId: template.id,
          skinId: skin?.id ?? 'plain',
        );
        if (context.mounted) {
          context.push(
            '/editor',
            extra: {
              'env': env,
              'template': template,
              'catalogue': catalogue,
              'projectId': p.id,
            },
          );
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  LayoutBuilder(
                    builder: (_, constraints) => PickerPreview(
                      template: template,
                      skin: skin ?? catalogue.skins.first,
                      dressed: dressed,
                      filter: catalogue.filters.first,
                      width: constraints.maxWidth,
                    ),
                  ),
                  if (locked)
                    const Positioned(
                      top: 6,
                      right: 6,
                      child: SpecialBadge(locked: true),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          Text(
            tr(context, 'photosCount')
                .replaceAll('{n}', '${template.slots.length}'),
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      ),
    );
  }
}
