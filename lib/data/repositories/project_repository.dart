import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/project.dart';
import '../models/project_look.dart';
import 'project_photos.dart';
import 'project_store.dart';

/// Project list. Notifier keeps the home list and the editor title in
/// sync; persistence lives in [ProjectStore] (lihat `project_store.dart`).
class ProjectsNotifier extends Notifier<List<Project>> {
  @override
  List<Project> build() => ref.watch(projectStoreProvider).load();

  Future<void> _save(List<Project> next) async {
    state = next;
    await ref.read(projectStoreProvider).save(next);
  }

  Future<Project> create({
    required String name,
    required String templateId,
    String skinId = 'plain',
  }) async {
    final p = Project.create(
        name: name,
        templateId: templateId,
        skinId: skinId,
        existingCount: state.length);
    await _save([...state, p]);
    return p;
  }

  /// Identical copy with a fresh id, like the original Duplikat. Its photos
  /// are copied too, so the duplicate opens with the same slots filled.
  Future<void> duplicate(String id) async {
    final src = byId(id);
    if (src == null) return;
    final copy = src.duplicated(state.length);
    await _save([...state, copy]);
    await (await ProjectPhotos.open()).copy(src.id, copy.id);
  }

  Future<void> _patch(
      String id, Project Function(Project p) f) async {
    await _save([for (final p in state) p.id == id ? f(p) : p]);
  }

  Future<void> setSkin(String id, String skinId) async {
    await _patch(id, (p) => p.touched().copyWithSkin(skinId));
  }

  Future<void> setTemplate(String id, String templateId) async {
    await _patch(id, (p) => p.touched().copyWithTemplate(templateId));
  }

  Future<void> rename(String id, String name) async {
    await _save(
        [for (final p in state) p.id == id ? p.renamed(name) : p]);
  }

  /// Marks a project edited now, optionally updating its photo count and
  /// the per-slot file names.
  Future<void> touch(String id,
      {int? photoCount,
      List<String>? photoNames,
      List<String>? crops,
      ProjectLook? look}) async {
    await _save([
      for (final p in state)
        p.id == id
            ? p.touched(
                photoCount: photoCount,
                photoNames: photoNames,
                crops: crops,
                look: look)
            : p
    ]);
  }

  Future<void> remove(String id) async {
    await _save([for (final p in state) if (p.id != id) p]);
    await (await ProjectPhotos.open()).delete(id);
  }

  Project? byId(String id) {
    for (final p in state) {
      if (p.id == id) return p;
    }
    return null;
  }
}

final projectsProvider =
    NotifierProvider<ProjectsNotifier, List<Project>>(
        ProjectsNotifier.new);
