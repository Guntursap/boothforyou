import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../components/project_tile.dart';
import '../../../core/catalogue/catalogue_repository.dart';
import '../../../core/env/app_env.dart';
import '../../../data/models/project.dart';
import '../home_format.dart';
import '../project_actions.dart';
import '../project_tile_menu.dart';
import 'project_preview.dart';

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
        return ProjectTile(
          title: p.name,
          subtitle: t == null
              ? ''
              : '${p.photoCount} · ${editedLabel(context, p.updatedAt)}',
          preview: t == null
              ? const ProjectPreviewMissing()
              : ProjectPreview(
                  template: t,
                  skin: skinOf(catalogue, p.skinId),
                  filter: catalogue.filters.first,
                  catalogBase: catalogBaseOf(env.catalogUrl),
                ),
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
        );
      },
    );
  }
}
