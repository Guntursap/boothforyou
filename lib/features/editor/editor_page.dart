import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/catalogue/catalogue_repository.dart';
import '../../core/catalogue/models.dart';
import '../../core/env/app_env.dart';
import '../../core/image/photo_capture.dart';
import '../../core/image/photo_import.dart';
import '../../core/render/photo_adjust.dart';
import '../../core/special/anniversary.dart';
import '../../core/widgets/rename_project_dialog.dart';
import '../../data/models/project.dart';
import '../../data/providers/app_providers.dart';
import '../../data/repositories/project_photos.dart';
import '../../data/repositories/project_repository.dart';
import '../../l10n/strings.dart';
import '../capture/booth_capture.dart';
import '../settings/special_lock_sheet.dart';
import 'editor_controller.dart';
import 'editor_export.dart';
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

  /// Durable photo store; null = the real app-support folder.
  final ProjectPhotos? photos;

  /// Hero tag kanvas; default `'project-$projectId'` (Home -> Editor).
  final String? heroTag;

  const EditorPage({
    super.key,
    required this.env,
    required this.catalogue,
    required this.template,
    required this.projectId,
    this.photos,
    this.heroTag,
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
  ProjectPhotos? _photoStore;

  /// Serialises the photo-folder writes so a later sync always wins.
  Future<void> _persist = Future.value();

  /// JSON look terakhir yang sudah disimpan/dijadwalkan; dipakai sebagai
  /// penjaga supaya notifikasi seleksi/tool tidak ikut menulis.
  String _savedLook = '';
  Timer? _lookTimer;
  late final ProjectsNotifier _projects;

  @override
  void initState() {
    super.initState();
    // Restore the project's saved skin (the picker stores the seasonal
    // pick here); fall back to the template default for old projects.
    SkinDef? savedSkin;
    Project? project;
    try {
      final projects = ref.read(projectsProvider);
      for (final p in projects) {
        if (p.id == widget.projectId) {
          savedSkin = widget.catalogue.skinById(p.skinId);
          project = p;
          break;
        }
      }
    } catch (_) {}
    _c = EditorController(
      catalogue: widget.catalogue,
      template: widget.template,
      initialSkin: savedSkin,
    );
    _projects = ref.read(projectsProvider.notifier);
    if (project != null) _c.restoreLook(project.look);
    _savedLook = jsonEncode(_c.projectLook.toJson());
    // Listener after the restore: restoring must not count as an edit.
    _c.addListener(_onLookEdited);
    _photoStore = widget.photos;
    _booth = BoothPhotoCapture(
      openBooth: (frames) => context.push<List<File>>('/booth?frames=$frames'),
    );
    _restorePhotos();
  }

  @override
  void dispose() {
    _lookTimer?.cancel();
    _c.removeListener(_onLookEdited);
    final look = _c.projectLook;
    final dirty = jsonEncode(look.toJson()) != _savedLook;
    _c.dispose();
    if (dirty) {
      _persist = _persist
          .then((_) => _projects.touch(widget.projectId, look: look))
          .catchError((Object _) {});
    }
    super.dispose();
  }

  /// Notifikasi controller: tulis look hanya bila isinya berubah.
  void _onLookEdited() {
    final json = jsonEncode(_c.projectLook.toJson());
    if (json == _savedLook) return;
    _lookTimer?.cancel();
    _lookTimer = Timer(const Duration(milliseconds: 300), _writeLook);
  }

  /// Debounce: slider/ketikan tidak menulis SharedPreferences tiap frame.
  void _writeLook() {
    _lookTimer = null;
    final look = _c.projectLook;
    _savedLook = jsonEncode(look.toJson());
    _persist = _persist.then((_) async {
      if (!mounted) return;
      await _projects.touch(widget.projectId, look: look);
    }).catchError((Object _) {});
  }

  Future<ProjectPhotos> _photos() async =>
      _photoStore ??= await ProjectPhotos.open();

  /// Reopening a project puts its saved slot files back (missing files just
  /// leave their slot empty).
  Future<void> _restorePhotos() async {
    Project? project;
    for (final p in ref.read(projectsProvider)) {
      if (p.id == widget.projectId) {
        project = p;
        break;
      }
    }
    if (project == null || project.photoNames.isEmpty) return;
    final files =
        await (await _photos()).load(widget.projectId, project.photoNames);
    if (!mounted) return;
    _c.restorePhotos(files);
    _c.restoreCrops([for (final c in project.crops) SlotCrop.decode(c)]);
    // Home tile count can drift from the folder (older rows, missing file):
    // one write settles it.
    if (project.photoCount != _c.filledCount) {
      await ref
          .read(projectsProvider.notifier)
          .touch(widget.projectId, photoCount: _c.filledCount);
    }
  }

  /// Mirrors the slots into the project folder (so reopening finds them)
  /// and keeps the home tile subtitle ("N · Diedit …") truthful.
  void _syncProjectPhotos() {
    final photos = List<File?>.of(_c.photos);
    final count = _c.filledCount;
    _persist = _persist.then((_) async {
      final names = await (await _photos()).sync(widget.projectId, photos);
      if (!mounted) return;
      await ref.read(projectsProvider.notifier).touch(
          widget.projectId,
          photoCount: count,
          photoNames: names,
          crops: _cropKeys());
    }).catchError((Object _) {});
  }

  List<String> _cropKeys() => [for (final c in _c.slotCrops) c.key];

  /// Framing-only change: no file IO, just the project row.
  void _syncCrops() {
    _persist = _persist.then((_) async {
      if (!mounted) return;
      await ref
          .read(projectsProvider.notifier)
          .touch(widget.projectId, crops: _cropKeys());
    }).catchError((Object _) {});
  }

  /// Nama proyek tersimpan; '' bila id belum ada di daftar (build memakai
  /// nama layout sebagai cadangan, tetap ikut `_c.layout`).
  String _storedName(List<Project> projects) {
    for (final p in projects) {
      if (p.id == widget.projectId) return p.name;
    }
    return '';
  }

  /// "{template} · {status}" subtitle like the original.
  String _photoStatus() {
    final n = _c.filledCount;
    if (n == 0) return tr(context, 'noPhotos');
    return tr(context, 'photosCount').replaceAll('{n}', '$n');
  }

  Future<void> _addFromGallery(List<int> slots) async {
    final picked = await _gallery.capture(slots: slots.length);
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
    final picked = await _gallery.capture(slots: 1);
    if (!mounted || picked.isEmpty) return;
    _c.fill([slot], picked);
    _syncProjectPhotos();
  }

  /// Reset: grading back to default and the framing back to the
  /// automatic cover crop.
  void _resetSelected() {
    final slot = _c.selected;
    if (slot == null) return;
    _c.resetAdjust();
    _c.resetCrop(slot);
    _syncCrops();
  }

  /// Gesture end on a slot: remember the framing and persist it.
  void _onCropChanged(int slot, SlotCrop crop) {
    _c.setCrop(slot, crop);
    _syncCrops();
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
    final storedName = ref.watch(projectsProvider.select(_storedName));
    final locked = specialLocked(
      pin: ref.watch(specialPinProvider),
      unlocked: ref.watch(specialUnlockedProvider),
    );
    final lockedSkinIds = locked
        ? lockedSkinIdsFor([for (final s in widget.catalogue.skins) s.id])
        : const <String>{};
    final lockedLayoutIds = locked
        ? lockedTemplateIdsFor([for (final t in widget.catalogue.templates) t.id])
        : const <String>{};
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        final name = storedName.isEmpty ? _c.layout.name : storedName;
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
                  onCropChanged: _onCropChanged,
                  exporting: _exporting,
                  heroTag: widget.heroTag ?? 'project-${widget.projectId}',
                ),
              ),
              EditorPanelHost(
                controller: _c,
                catalogue: widget.catalogue,
                onGallery: _addFromGallery,
                onBooth: _addFromBooth,
                onReplace: _replaceFromGallery,
                onCrop: _cropSelected,
                onReset: _resetSelected,
                onPhotosChanged: _syncProjectPhotos,
                onPickLayout: (t) async {
                  if (lockedLayoutIds.contains(t.id) && t.id != _c.layout.id) {
                    await showSpecialLockSheet(context, ref);
                    if (!context.mounted || !ref.read(specialUnlockedProvider)) {
                      return;
                    }
                  }
                  _pickLayout(t);
                },
                onPickSkin: (s) async {
                  if (lockedSkinIds.contains(s.id) && s.id != _c.skin.id) {
                    await showSpecialLockSheet(context, ref);
                    if (!context.mounted || !ref.read(specialUnlockedProvider)) {
                      return;
                    }
                  }
                  _pickSkin(s);
                },
                lockedSkinIds: lockedSkinIds,
                lockedTemplateIds: lockedLayoutIds,
              ),
            ],
          ),
        );
      },
    );
  }
}
