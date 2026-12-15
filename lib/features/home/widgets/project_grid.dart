import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../components/project_tile.dart';
import '../../../core/catalogue/catalogue_repository.dart';
import '../../../core/catalogue/models.dart';
import '../../../core/env/app_env.dart';
import '../../../core/render/photo_adjust.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../data/models/project.dart';
import '../../../data/repositories/project_slot_photos.dart';
import '../home_format.dart';
import '../project_actions.dart';
import '../project_tile_menu.dart';
import 'project_preview.dart';
import 'project_preview_missing.dart';

/// Grid dua kolom berisi [ProjectTile] untuk setiap proyek.
class ProjectGrid extends ConsumerWidget {
  final List<Project> projects;
  final Catalogue catalogue;
  final AppEnv env;

  const ProjectGrid({
    super.key,
    required this.projects,
    required this.catalogue,
    required this.env,
  });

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
        final t = templateOf(catalogue, p.templateId);
        final photos = ref.watch(slotPhotosProvider(p.id));
        final preview = t == null
            ? const ProjectPreviewMissing()
            : ProjectPreview(
                template: t,
                skin: skinOf(catalogue, p.skinId),
                filters: [
                  for (var s = 0; s < t.slots.length; s++)
                    filterOf(catalogue, p.look.slotAt(s).filterId),
                ],
                adjusts: [for (final l in p.look.slots) l.adjust],
                mirrored: [for (final l in p.look.slots) l.mirrored],
                crops: [for (final c in p.crops) SlotCrop.decode(c)],
                captionText: captionOf(p, t,
                    now: DateTime.now(),
                    locale: Localizations.localeOf(context).languageCode),
                background: p.look.background == null
                    ? null
                    : parseHex(p.look.background),
                captionColor: p.look.captionColor == null
                    ? null
                    : parseHex(p.look.captionColor),
                photos: photos.value ?? const [],
                loading: photos.isLoading && !photos.hasValue,
              );
        return _AppearOnce(
          index: i,
          child: ProjectTile(
          title: p.name,
          subtitle: t == null
              ? ''
              : '${p.photoCount} · ${editedLabel(context, p.updatedAt)}',
          preview: Hero(tag: 'project-${p.id}', child: preview),
          onOpen: t == null
              ? null
              : () => openEditor(
                    context,
                    env: env,
                    catalogue: catalogue,
                    template: t,
                    projectId: p.id,
                  ),
          onMenu: t == null
              ? null
              : () => showProjectTileMenu(
                    context,
                    ref,
                    p,
                    env: env,
                    catalogue: catalogue,
                  ),
          ),
        );
      },
    );
  }
}

/// Muncul sekali setelah frame pertama: stagger ringan per indeks grid.
class _AppearOnce extends StatefulWidget {
  final int index;
  final Widget child;
  const _AppearOnce({required this.index, required this.child});

  @override
  State<_AppearOnce> createState() => _AppearOnceState();
}

class _AppearOnceState extends State<_AppearOnce> {
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _shown = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final duration = AppTokens.motionSlow +
        Duration(milliseconds: (widget.index < 6 ? widget.index : 6) * 40);
    return AnimatedOpacity(
      opacity: _shown ? 1 : 0,
      duration: duration,
      curve: Curves.easeOut,
      child: AnimatedSlide(
        offset: _shown ? Offset.zero : const Offset(0, 0.06),
        duration: duration,
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
