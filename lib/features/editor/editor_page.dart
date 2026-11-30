import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/catalogue/catalogue_repository.dart';
import '../../core/catalogue/models.dart';
import '../../core/env/app_env.dart';
import '../../core/image/photo_capture.dart';
import '../../core/image/photo_import.dart';
import '../../core/widgets/rename_project_dialog.dart';
import '../../data/models/project.dart';
import '../../data/providers/app_providers.dart';
import '../../data/repositories/project_repository.dart';
import '../../l10n/strings.dart';
import '../capture/booth_capture.dart';
import 'editor_controller.dart';
import 'editor_export.dart';
import 'panels/tool_rail.dart';
import 'widgets/editor_app_bar.dart';
import 'widgets/editor_canvas_area.dart';
import 'widgets/editor_panel_host.dart';

/// Full editor: tool rail (Foto/Layout/Bingkai/Filter/Atur/Teks),
/// gesture-edited canvas, skin/filter/adjust/caption panels, undo,
/// project rename, export sheet.
/// Session state lives in [EditorController]; this widget only wires
/// Riverpod side-effects (project store), navigation, and export.
class EditorPage extends ConsumerStatefulWidget {
  final AppEnv env;
  final Catalogue catalogue;
  final LayoutTemplate template;
  final String projectId;

  const EditorPage({
    super.key,
    required this.env,
    required this.catalogue,
    required this.template,
    required this.projectId,
  });

  @override
  ConsumerState<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends ConsumerState<EditorPage> {
  final _boundary = GlobalKey();
  late final EditorController _c;
  final _gallery = const GalleryPhotoCapture();
  late final BoothPhotoCapture _booth;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    // Restore the project's saved skin (the picker stores the seasonal
    // pick here); fall back to the template default for old projects.
    SkinDef? savedSkin;
    try {
      final projects = ref.read(projectsProvider);
      for (final p in projects) {
        if (p.id == widget.projectId) {
          savedSkin = widget.catalogue.skinById(p.skinId);
          break;
        }
      }
    } catch (_) {}
    _c = EditorController(
      catalogue: widget.catalogue,
      template: widget.template,
      initialSkin: savedSkin,
    );
    _booth = BoothPhotoCapture(
      openBooth: (frames) => context.push<List<File>>('/booth?frames=$frames'),
    );
    _syncProjectPhotos();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// Keeps the home tile subtitle ("N · Diedit …") truthful.
  void _syncProjectPhotos() {
    ref
        .read(projectsProvider.notifier)
        .touch(widget.projectId, photoCount: _c.filledCount);
  }

  String _projectName(List<Project> projects) {
    for (final p in projects) {
      if (p.id == widget.projectId) return p.name;
    }
    return _c.layout.name;
  }

  /// "{template} · {status}" subtitle like the original.
  String _photoStatus() {
    final n = _c.filledCount;
    if (n == 0) return tr(context, 'noPhotos');
    return tr(context, 'photosCount').replaceAll('{n}', '$n');
  }

  Future<void> _addFromGallery(List<int> slots) async {
    final s = _c.layout.slots[slots.first.clamp(0, _c.layout.slots.length - 1)];
    final picked = await _gallery.capture(
      slots: slots.length,
      aspect: s.w / s.h,
    );
    if (!mounted || picked.isEmpty) return;
    _c.fill(slots, picked);
    _syncProjectPhotos();
  }

  Future<void> _addFromBooth(List<int> slots) async {
    final files = await _booth.capture(slots: slots.length);
    if (!mounted || files.isEmpty) return;
    _c.fill(slots, files);
    _syncProjectPhotos();
  }

  /// Ganti: pick one photo straight into the selected slot.
  Future<void> _replaceFromGallery(int slot) async {
    final s = _c.layout.slots[slot.clamp(0, _c.layout.slots.length - 1)];
    final picked = await _gallery.capture(slots: 1, aspect: s.w / s.h);
    if (!mounted || picked.isEmpty) return;
    _c.fill([slot], picked);
    _syncProjectPhotos();
  }

  /// Potong: re-crop the selected slot's file in place.
  Future<void> _cropSelected(int slot) async {
    final cur = _c.photos[slot];
    if (cur == null) return;
    final s = _c.layout.slots[slot.clamp(0, _c.layout.slots.length - 1)];
    final next = await cropToAspect(cur, s.w / s.h);
    if (!mounted) return;
    _c.fill([slot], [next]);
    _syncProjectPhotos();
  }

  Future<void> _export() {
    return exportEditor(
      context: context,
      controller: _c,
      boundaryKey: _boundary,
      prefs: ref.read(prefsServiceProvider),
      onExportingChanged: (v) => setState(() => _exporting = v),
      onExported: () async => _syncProjectPhotos(),
    );
  }

  Future<void> _rename(String current) async {
    final name = await showRenameProjectDialog(context, current);
    if (name == null) return;
    await ref.read(projectsProvider.notifier).rename(widget.projectId, name);
  }

  void _pickSkin(SkinDef s) {
    _c.pickSkin(s);
    ref.read(projectsProvider.notifier).setSkin(widget.projectId, s.id);
  }

  void _pickLayout(LayoutTemplate t) {
    if (t.id == _c.layout.id) return;
    _c.pickLayout(t);
    ref.read(projectsProvider.notifier).setTemplate(widget.projectId, t.id);
    _syncProjectPhotos();
  }

  @override
  Widget build(BuildContext context) {
    final projects = ref.watch(projectsProvider);
    final catalogBase = catalogBaseOf(widget.env.catalogUrl);
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        final name = _projectName(projects);
        return Scaffold(
          appBar: EditorAppBar(
            projectName: name,
            subtitle: '${_c.layout.name} · ${_photoStatus()}',
            canUndo: _c.canUndo,
            busy: _c.busy,
            onBack: () => context.pop(),
            onRename: () => _rename(name),
            onUndo: () {
              _c.undo();
              _syncProjectPhotos();
            },
            onExport: _export,
          ),
          body: Column(
            children: [
              Expanded(
                child: EditorCanvasArea(
                  controller: _c,
                  boundaryKey: _boundary,
                  exporting: _exporting,
                  catalogBase: catalogBase,
                ),
              ),
              EditorPanelHost(
                controller: _c,
                catalogue: widget.catalogue,
                catalogBase: catalogBase,
                onGallery: _addFromGallery,
                onBooth: _addFromBooth,
                onReplace: _replaceFromGallery,
                onCrop: _cropSelected,
                onPhotosChanged: _syncProjectPhotos,
                onPickLayout: _pickLayout,
                onPickSkin: _pickSkin,
              ),
              ToolRail(tool: _c.tool, onPick: _c.setTool),
            ],
          ),
        );
      },
    );
  }
}
