import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/catalogue/catalogue_repository.dart';
import '../../core/catalogue/models.dart';
import '../../core/env/app_env.dart';
import '../../data/providers/app_providers.dart';
import '../../data/repositories/project_repository.dart';
import '../../l10n/strings.dart';
import '../../widgets/strip_thumb.dart';
import '../../widgets/template_canvas.dart';

/// Template picker: one chip row (Siap pakai + categories) + previews.
/// Siap pakai lists ready-made presets — one card per non-plain skin on
/// Classic Strip (3 foto), matching the original Play picker. Other
/// categories show schematic minis. Tapping a card creates a project
/// and opens the editor.
class TemplatePickerScreen extends ConsumerStatefulWidget {
  final AppEnv env;
  const TemplatePickerScreen({super.key, required this.env});
  @override
  ConsumerState<TemplatePickerScreen> createState() =>
      _TemplatePickerScreenState();
}

class _TemplatePickerScreenState extends ConsumerState<TemplatePickerScreen> {
  /// 'presets', 'all', or a template category. Default matches Play.
  String _category = 'presets';

  /// Play chip order. Halloween/photobox stay under 'all' only.
  static const _chipOrder = [
    'presets',
    'all',
    'grid',
    'strip',
    'single',
    'polaroid',
    'collage',
    'story',
  ];

  static const _categoryKeys = {
    'presets': 'catPresets',
    'all': 'all',
    'grid': 'catGrid',
    'strip': 'catStrip',
    'single': 'catSingle',
    'polaroid': 'catPolaroid',
    'collage': 'catCollage',
    'story': 'catStory',
    'photobox': 'catPhotobox',
    'halloween': 'catHalloween',
  };

  @override
  Widget build(BuildContext context) {
    final catalogueAsync = ref.watch(catalogueProvider);
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'templatesTitle'))),
      body: catalogueAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Catalogue failed: $e')),
        data: (cat) {
          final season = cat.activeEvent(DateTime.now())?.season;
          final presetSkins = [
            for (final s in cat.bingkaiSkins(season))
              if (s.id != 'plain') s,
          ];
          final base = cat.templateById('strip_classic_3') ??
              (cat.templates.isNotEmpty ? cat.templates.first : null);

          final List<LayoutTemplate> items;
          if (_category == 'presets') {
            items = [
              if (base != null) ...[for (final _ in presetSkins) base],
            ];
          } else if (_category == 'all') {
            items = cat.templates;
          } else {
            items =
                cat.templates.where((t) => t.category == _category).toList();
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _chips(
                labels: _chipOrder,
                titleOf: (c) => tr(context, _categoryKeys[c] ?? 'all'),
                selected: _category,
                onPick: (c) => setState(() => _category = c),
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.62,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    if (_category == 'presets' && base != null) {
                      final skin = presetSkins[i];
                      return _Card(
                        template: base,
                        catalogue: cat,
                        env: widget.env,
                        skin: skin,
                        dressed: true,
                        titleOverride: skin.name,
                        proOverride: skin.isPro,
                      );
                    }
                    return _Card(
                      template: items[i],
                      catalogue: cat,
                      env: widget.env,
                      skin: null,
                      dressed: false,
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _chips({
    required List<String> labels,
    required String Function(String) titleOf,
    required String selected,
    required void Function(String) onPick,
  }) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          for (final id in labels)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: InkWell(
                onTap: () => onPick(id),
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: id == selected
                        ? const Color(0xFFF0A35E)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: id == selected
                          ? const Color(0xFFF0A35E)
                          : Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                  child: Text(
                    titleOf(id),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: id == selected
                          ? Colors.black87
                          : Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Card extends ConsumerWidget {
  final LayoutTemplate template;
  final Catalogue catalogue;
  final AppEnv env;

  /// Skin for dressed (preset) cards; null → schematic StripThumb.
  final SkinDef? skin;

  final bool dressed;

  /// Preset cards show the skin name, not Classic Strip.
  final String? titleOverride;

  /// Preset PRO badge follows the skin, not the base template.
  final bool? proOverride;

  const _Card({
    required this.template,
    required this.catalogue,
    required this.env,
    required this.skin,
    this.dressed = true,
    this.titleOverride,
    this.proOverride,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showPro = proOverride ?? template.isPro;
    final title = titleOverride ?? template.name;
    return InkWell(
      onTap: () async {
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
                    builder: (_, constraints) => dressed
                        ? ColoredBox(
                            color: const Color(0xFF1C1C1E),
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.contain,
                                child: TemplateCanvas(
                                  layout: template,
                                  skin: skin ?? catalogue.skins.first,
                                  filters: [catalogue.filters.first],
                                  photos: const [],
                                  captionText:
                                      template.caption?.resolve(
                                        DateTime.now(),
                                      ) ??
                                      '',
                                  displayWidth: constraints.maxWidth,
                                  catalogBase: catalogBaseOf(env.catalogUrl),
                                ),
                              ),
                            ),
                          )
                        : ColoredBox(
                            color: const Color(0xFF1C1C1E),
                            child: Center(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: StripThumb(
                                  template: template,
                                  width: constraints.maxWidth * 0.42,
                                ),
                              ),
                            ),
                          ),
                  ),
                  if (showPro)
                    const Positioned(top: 6, right: 6, child: _ProBadge()),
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
            tr(
              context,
              'photosCount',
            ).replaceAll('{n}', '${template.slots.length}'),
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProBadge extends StatelessWidget {
  const _ProBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFA8A25E),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text(
        'PRO',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      ),
    );
  }
}
