import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../components/empty_state.dart';
import '../../components/project_menu.dart';
import '../../components/project_tile.dart';
import '../../core/catalogue/catalogue_repository.dart';
import '../../core/catalogue/models.dart';
import '../../core/env/app_env.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/models/project.dart';
import '../../data/providers/app_providers.dart';
import '../../data/repositories/project_repository.dart';
import '../../core/widgets/rename_project_dialog.dart';
import '../../widgets/template_canvas.dart';
import '../../l10n/strings.dart';
import 'event_promo.dart';

/// Project home: title + settings shortcut, active event card, project
/// list (or the empty state), "Proyek baru" entry points.
/// Shows the active-event promo sheet once per event (like the original).
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _promoArmed = true;

  @override
  Widget build(BuildContext context) {
    final env = ref.watch(envProvider);
    final projects = ref.watch(projectsProvider);
    final catalogue = ref.watch(catalogueProvider).asData?.value;
    final event = catalogue?.activeEvent(DateTime.now());
    if (_promoArmed && event != null) {
      _promoArmed = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        maybeShowEventPromo(context, event, ref.read(prefsServiceProvider));
      });
    }
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/new'),
        backgroundColor: const Color(0xFFF0A35E),
        foregroundColor: Colors.black87,
        label: Text(tr(context, 'newProject')),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.pad),
          child: Builder(
            builder: (context) {
              final event = catalogue?.activeEvent(DateTime.now());
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        tr(context, 'homeTitle'),
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      Spacer(),
                      IconButton(
                        icon: Icon(Icons.settings_outlined),
                        color: Theme.of(context).colorScheme.onSurface,
                        onPressed: () => context.push('/settings'),
                      ),
                    ],
                  ),
                  if (event != null) ...[
                    SizedBox(height: 12),
                    EventPromoCard(event: event),
                  ],
                  Expanded(
                    child: projects.isEmpty || catalogue == null
                        ? EmptyState(
                            illustration: _EmptyIllustration(),
                            title: tr(context, 'homeEmpty'),
                            subtitle: tr(context, 'homeEmptySub'),
                            actionLabel: tr(context, 'newProject'),
                            onAction: () => context.push('/new'),
                          )
                        : _ProjectList(
                            projects: projects,
                            catalogue: catalogue,
                            env: env,
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ProjectList extends ConsumerWidget {
  final List<Project> projects;
  final Catalogue catalogue;
  final AppEnv env;

  const _ProjectList({
    required this.projects,
    required this.catalogue,
    required this.env,
  });

  LayoutTemplate? _template(String id) {
    for (final t in catalogue.templates) {
      if (t.id == id) return t;
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GridView.builder(
      padding: const EdgeInsets.only(top: 12, bottom: 88),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.62,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: projects.length,
      itemBuilder: (_, i) {
        final p = projects[i];
        final t = _template(p.templateId);
        return ProjectTile(
          title: p.name,
          subtitle: t == null
              ? ''
              : '${p.photoCount} · ${_editedStatic(context, p.updatedAt)}',
          preview: t == null
              ? ColoredBox(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                )
              : FittedBox(
                  fit: BoxFit.contain,
                  child: TemplateCanvas(
                    layout: t,
                    skin: _skinOfStatic(catalogue, p.skinId),
                    filters: [catalogue.filters.first],
                    photos: const [],
                    captionText: t.caption?.resolve(DateTime.now()) ?? '',
                    displayWidth: t.canvasW,
                    catalogBase: catalogBaseOf(env.catalogUrl),
                  ),
                ),
          onOpen: t == null
              ? null
              : () => context.push(
                  '/editor',
                  extra: {
                    'env': env,
                    'template': t,
                    'catalogue': catalogue,
                    'projectId': p.id,
                  },
                ),
          onMenu: t == null ? null : () => _tileMenu(context, ref, p),
        );
      },
    );
  }

  Future<void> _tileMenu(BuildContext context, WidgetRef ref, Project p) async {
    final action = await showProjectMenuSheet(
      context,
      title: p.name,
      items: [
        ProjectMenuItem(
          icon: Icons.edit_outlined,
          label: tr(context, 'menuEdit'),
          value: 'edit',
        ),
        ProjectMenuItem(
          icon: Icons.copy_outlined,
          label: tr(context, 'menuDuplicate'),
          value: 'duplicate',
        ),
        ProjectMenuItem(
          icon: Icons.drive_file_rename_outline,
          label: tr(context, 'renameTitle'),
          value: 'rename',
        ),
        ProjectMenuItem(
          icon: Icons.delete_outlined,
          label: tr(context, 'delete'),
          value: 'delete',
          danger: true,
        ),
      ],
    );
    if (!context.mounted || action == null) return;
    final notifier = ref.read(projectsProvider.notifier);
    switch (action) {
      case 'edit':
        final t = _template(p.templateId);
        if (t != null && context.mounted) {
          context.push(
            '/editor',
            extra: {
              'env': env,
              'template': t,
              'catalogue': catalogue,
              'projectId': p.id,
            },
          );
        }
      case 'duplicate':
        await notifier.duplicate(p.id);
      case 'rename':
        final name = await showRenameProjectDialog(context, p.name);
        if (name != null) await notifier.rename(p.id, name);
      case 'delete':
        await _confirmDelete(context, ref, p);
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Project p,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
        title: Text(tr(context, 'deleteAsk')),
        content: Text(
          tr(context, 'deleteBody'),
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr(context, 'cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr(context, 'delete')),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(projectsProvider.notifier).remove(p.id);
    }
  }
}

/// Strip outline + orange "+" badge, approximating the original empty art.
class _EmptyIllustration extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      height: 190,
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline,
                  width: 3,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < 3; i++)
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Positioned(
            right: 6,
            bottom: 52,
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.add,
                color: Theme.of(context).colorScheme.onPrimary,
                size: 32,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

SkinDef _skinOfStatic(Catalogue catalogue, String id) {
  for (final s in catalogue.skins) {
    if (s.id == id) return s;
  }
  return catalogue.skins.first;
}

String _editedStatic(BuildContext context, DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  if (diff <= 0) return tr(context, 'editedToday');
  if (diff == 1) return tr(context, 'editedYesterday');
  final dd = d.day.toString().padLeft(2, '0');
  final mm = d.month.toString().padLeft(2, '0');
  return '$dd/$mm/${d.year}';
}
