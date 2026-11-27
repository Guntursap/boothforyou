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

/// Template picker: seasonal skin chips + category chips + previews.
/// The seasonal row dresses every card with the selected skin (full
/// renders); without seasonal content the grid shows schematic minis.
/// Tapping a card creates a project and opens the editor for it.
class TemplatePickerScreen extends ConsumerStatefulWidget {
  final AppEnv env;
  const TemplatePickerScreen({super.key, required this.env});
  @override
  ConsumerState<TemplatePickerScreen> createState() =>
      _TemplatePickerScreenState();
}

class _TemplatePickerScreenState
    extends ConsumerState<TemplatePickerScreen> {
  /// Selected seasonal skin id for row 1. Empty = no seasonal row.
  String _skinId = '';
  bool _skinInit = false;

  /// 'all' or a template category for row 2.
  String _category = 'all';

  static const _categoryKeys = {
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
        loading: () =>
            const Center(child: CircularProgressIndicator()),
        error: (e, _) =>
            Center(child: Text('Catalogue failed: $e')),
        data: (cat) {
          final seasonal = cat.seasonalSkins(
              cat.activeEvent(DateTime.now())?.season);
          if (!_skinInit && seasonal.isNotEmpty) {
            _skinId = seasonal.first.id;
            _skinInit = true;
          }
          final skin = seasonal.isEmpty
              ? null
              : seasonal.firstWhere((s) => s.id == _skinId,
                  orElse: () => seasonal.first);
          final dressed = skin != null;
          final items = _category == 'all'
              ? cat.templates
              : cat.templates
                  .where((t) => t.category == _category)
                  .toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (dressed)
                _chips(
                  labels: [for (final s in seasonal) s.id],
                  titleOf: (id) => seasonal
                      .firstWhere((s) => s.id == id)
                      .name,
                  selected: skin.id,
                  onPick: (id) => setState(() => _skinId = id),
                ),
              _chips(
                labels: [
                  'all',
                  for (final c in cat.categories) c,
                ],
                titleOf: (c) => c == 'all'
                    ? tr(context, 'all')
                    : tr(
                        context, _categoryKeys[c] ?? 'all'),
                selected: _category,
                onPick: (c) => setState(() => _category = c),
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate:
                      SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.62,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: items.length,
                  itemBuilder: (_, i) => _Card(
                      template: items[i],
                      catalogue: cat,
                      env: widget.env,
                      skin: skin,
                      dressed: dressed),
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
                      horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: id == selected
                        ? const Color(0xFFF0A35E)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: id == selected
                          ? const Color(0xFFF0A35E)
                          : Theme.of(context)
                              .colorScheme
                              .outlineVariant,
                    ),
                  ),
                  child: Text(
                    titleOf(id),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: id == selected
                          ? Colors.black87
                          : Theme.of(context)
                              .colorScheme
                              .onSurface,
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
  /// Active seasonal skin for the dressed grid, or null for the
  /// schematic fallback (no seasonal content), like the original.
  final SkinDef? skin;

  final bool dressed;
  const _Card(
      {required this.template,
      required this.catalogue,
      required this.env,
      required this.skin,
      this.dressed = true});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          context.push('/editor', extra: {
            'env': env,
            'template': template,
            'catalogue': catalogue,
            'projectId': p.id,
          });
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
                                  skin: skin ??
                                      catalogue.skins.first,
                                  filter:
                                      catalogue.filters.first,
                                  photos: const [],
                                  captionText: template.caption
                                          ?.resolve(
                                              DateTime.now()) ??
                                      '',
                                  displayWidth:
                                      constraints.maxWidth,
                                  catalogBase: catalogBaseOf(env.catalogUrl),
                                ),
                              ),
                            ),
                          )
                        : ColoredBox(
                            color: const Color(0xFF1C1C1E),
                            child: Center(
                              child: ClipRRect(
                                borderRadius:
                                    BorderRadius.circular(8),
                              child: StripThumb(
                                  template: template,
                                  width:
                                      constraints.maxWidth * 0.42,
                                )
                            ),
                          ),
                  )),
                  if (template.isPro)
                    const Positioned(
                      top: 6,
                      right: 6,
                      child: _ProBadge(),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            template.name,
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
    );
  }
}

class _ProBadge extends StatelessWidget {
  const _ProBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
