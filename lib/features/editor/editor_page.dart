import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as imglib;
import 'package:in_app_review/in_app_review.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/catalogue/catalogue_repository.dart';
import '../../core/catalogue/models.dart';
import '../../core/env/app_env.dart';
import '../../core/export/strip_exporter.dart';
import '../../core/image/photo_import.dart';
import '../../core/image/photo_source.dart';
import '../../core/render/photo_adjust.dart';
import '../../core/widgets/rename_project_dialog.dart';
import '../../data/models/export_preset.dart';
import '../../data/models/project.dart';
import '../../data/providers/app_providers.dart';
import '../../data/repositories/project_repository.dart';
import '../../l10n/strings.dart';
import '../../widgets/template_canvas.dart';
import '../../core/image/photo_capture.dart';
import '../capture/booth_capture.dart';
import 'editor_controller.dart';
import 'export_sheet.dart';
import 'panels/adjust_panel.dart';
import 'panels/caption_panel.dart';
import 'panels/filter_panel.dart';
import 'panels/foto_panel.dart';
import 'panels/layout_panel.dart';
import 'panels/skin_panel.dart';
import 'panels/tool_rail.dart';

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

  Future<void> _export() async {
    final prefs = ref.read(prefsServiceProvider);
    final longest = _c.layout.canvasW > _c.layout.canvasH
        ? _c.layout.canvasW
        : _c.layout.canvasH;
    final choice = await showExportOptions(
      context,
      empty: _c.filledCount == 0,
      format: prefs.exportFormat,
      sizeId: prefs.exportSize,
      canvasLongest: longest.round(),
    );
    if (choice == null || !mounted) return;
    await prefs.setExportFormat(choice.format);
    await prefs.setExportSize(choice.sizeId);
    final preset = ExportPreset.resolve(choice.sizeId);
    final useJpg = choice.format == 'jpg';
    // Hide the selection ring so it never lands in the export.
    _c.clearSelection();
    setState(() => _exporting = true);
    // Let one frame settle without chrome before capture.
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    _c.setBusy(true);
    try {
      final maxEdge = preset.edgeFor(longest.round());
      final raw = await StripExporter.capture(_boundary, maxEdge: maxEdge);
      if (raw == null) throw StateError('render null');
      final Uint8List bytes;
      final String ext;
      if (useJpg) {
        final img = imglib.decodeImage(raw);
        if (img == null) throw StateError('decode null');
        bytes = Uint8List.fromList(imglib.encodeJpg(img, quality: 90));
        ext = 'jpg';
      } else {
        bytes = raw;
        ext = 'png';
      }
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/boothforyou_${_c.layout.id}_${DateTime.now().millisecondsSinceEpoch}.$ext',
      );
      await file.writeAsBytes(bytes);
      if (!mounted) return;
      await saveExportToGallery(context, file.path);
      if (!mounted) return;
      await ref.read(prefsServiceProvider).bumpExportCount();
      _syncProjectPhotos();
      if (ref.read(prefsServiceProvider).exportCount == 3) {
        try {
          final review = InAppReview.instance;
          if (await review.isAvailable()) {
            await review.requestReview();
          }
        } catch (_) {}
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Export gagal: $e')));
      }
    } finally {
      if (mounted) {
        _c.setBusy(false);
        setState(() => _exporting = false);
      }
    }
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
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            leadingWidth: 54,
            leading: Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Center(
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: Color(0xFF1F1F1F),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.arrow_back, size: 20),
                    onPressed: () => context.pop(),
                  ),
                ),
              ),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        _projectName(projects),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 17),
                      ),
                    ),
                    const SizedBox(width: 4),
                    InkWell(
                      onTap: () async {
                        final name = await showRenameProjectDialog(
                          context,
                          _projectName(projects),
                        );
                        if (name != null) {
                          await ref
                              .read(projectsProvider.notifier)
                              .rename(widget.projectId, name);
                        }
                      },
                      child: const Icon(
                        Icons.edit_outlined,
                        size: 14,
                        color: Color(0xFF8E8E93),
                      ),
                    ),
                  ],
                ),
                Text(
                  '${_c.layout.name} · ${_photoStatus()}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ],
            ),
            actions: [
              Center(
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: Color(0xFF1F1F1F),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.undo_outlined, size: 20),
                    onPressed: _c.canUndo
                        ? () {
                            _c.undo();
                            _syncProjectPhotos();
                          }
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(right: 8, top: 6, bottom: 6),
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFF2994A),
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    iconSize: 20,
                  ),
                  onPressed: _c.busy ? null : _export,
                  icon: _c.busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(),
                        )
                      : const Icon(Icons.download_outlined, size: 20),
                  label: Text(tr(context, 'exportBtn')),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, viewport) {
                    // Play parity: canvas fits viewport minus breathing room
                    // (horizontal 20px, vertical 26px each side; measured:
                    // Duo/Bingkai 219x438 in 494, Duo/Layout 295x591 in 652,
                    // Wide/Layout 436x145 in 480x652, all centered).
                    final preview = _c.layout;
                    final vpw = viewport.maxWidth - 40;
                    final vph = viewport.maxHeight.isFinite
                        ? viewport.maxHeight - 52
                        : double.infinity;
                    var s = vph / preview.canvasH;
                    s = math.min(s, vpw / preview.canvasW);
                    s = s.clamp(0.05, 4.0);
                    return SingleChildScrollView(
                      padding: EdgeInsets.zero,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: viewport.maxHeight.isFinite
                              ? viewport.maxHeight
                              : 0.0,
                        ),
                        child: Center(
                          child: RepaintBoundary(
                            key: _boundary,
                            child: TemplateCanvas(
                              hideChrome: _exporting,
                              layout: _c.layout,
                              skin: _c.skin,
                              filters: [
                                for (var i = 0; i < _c.layout.slots.length; i++)
                                  _c.slotFilter(i),
                              ],
                              adjusts: [
                                for (var i = 0; i < _c.layout.slots.length; i++)
                                  _c.slotAdjust(i),
                              ],
                              mirrored: [
                                for (var i = 0; i < _c.layout.slots.length; i++)
                                  _c.slotMirrored(i),
                              ],
                              photos: [
                                for (final f in _c.photos)
                                  f == null ? null : PhotoSource.file(f),
                              ],
                              selectedSlot: _c.selected,
                              captionText: _c.captionText(DateTime.now()),
                              backgroundOverride: _c.backgroundOverride,
                              captionColor: _c.captionColor,
                              catalogBase: catalogBaseOf(widget.env.catalogUrl),
                              onSlotTap: _c.selectSlot,
                              displayWidth: preview.canvasW * s,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Container(
                // Play parity: panel heights match the original's measured
                // chrome (Bingkai 302, others 170) so the canvas viewport
                // (and its fit) follows automatically.
                height: _c.tool == EditorTool.bingkai ? 302 : 170,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainer,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                ),
                child: switch (_c.tool) {
                  EditorTool.foto => FotoPanel(
                    selected: _c.selected,
                    canRemove: _c.hasSelection,
                    onGallery: () => _addFromGallery(_c.targets(_c.selected)),
                    onBooth: () => _addFromBooth(_c.targets(_c.selected)),
                    onReplace: _c.hasSelection
                        ? () => _replaceFromGallery(_c.selected!)
                        : null,
                    onCrop: _c.hasSelection
                        ? () => _cropSelected(_c.selected!)
                        : null,
                    onMirror: _c.hasSelection ? _c.toggleMirror : null,
                    onReset: _c.hasSelection ? _c.resetAdjust : null,
                    onRemove: () {
                      _c.removeAt(_c.selected!);
                      _syncProjectPhotos();
                    },
                  ),
                  EditorTool.layout => LayoutPanel(
                    templates: _c.sameCategoryTemplates,
                    activeId: _c.layout.id,
                    onPick: _pickLayout,
                  ),
                  EditorTool.bingkai => SkinPanel(
                    skins: widget.catalogue.bingkaiSkins(
                      widget.catalogue.activeEvent(DateTime.now())?.season,
                    ),
                    activeSkinId: _c.skin.id,
                    layout: _c.layout,
                    bgOptions: _c.bgOptions,
                    bgSelected: _c.bgSelected,
                    dateOptions: _c.dateOptions,
                    dateSelected: _c.captionColor ?? _c.dateDefault,
                    captionPreview: _c.caption.text.isEmpty
                        ? (_c.layout.caption?.resolve(DateTime.now()) ?? '')
                        : _c.caption.text,
                    captionPreviewColor: _c.captionColor ?? _c.dateDefault,
                    onPickSkin: _pickSkin,
                    onPickBackground: _c.toggleBackground,
                    onPickCaptionColor: _c.toggleCaptionColor,
                    catalogBase: catalogBaseOf(widget.env.catalogUrl),
                  ),
                  EditorTool.filter => FilterPanel(
                    filters: widget.catalogue.filters,
                    activeId: _c.hasSelection
                        ? _c.slotFilterId(_c.selected!)
                        : EditorController.defaultFilterId,
                    hasSelection: _c.hasSelection,
                    photo: _c.hasSelection
                        ? PhotoSource.file(_c.photos[_c.selected!]!)
                        : null,
                    intensity: _c.hasSelection
                        ? _c.slotAdjust(_c.selected!).intensity
                        : 1.0,
                    onPick: (f) => _c.pickFilter(f),
                    onIntensity: (v) => _c.setAdjust(
                      _c
                          .slotAdjust(_c.selected!)
                          .copyWith(intensity: v.clamp(0.0, 1.0)),
                    ),
                    onApplyAll: _c.hasSelection
                        ? () {
                            final f = _c.slotFilter(_c.selected!);
                            final a = _c.slotAdjust(_c.selected!);
                            _c.pickFilter(f, all: true);
                            _c.setAdjust(a, all: true);
                          }
                        : null,
                  ),
                  EditorTool.atur => AdjustPanel(
                    adjust: _c.hasSelection
                        ? _c.slotAdjust(_c.selected!)
                        : const PhotoAdjust(),
                    hasSelection: _c.hasSelection,
                    onChanged: (a) => _c.setAdjust(a),
                    onReset: _c.hasSelection ? _c.resetAdjust : null,
                    onApplyAll: _c.hasSelection
                        ? () => _c.setAdjust(
                            _c.slotAdjust(_c.selected!),
                            all: true,
                          )
                        : null,
                  ),
                  EditorTool.teks => CaptionPanel(
                    show: _c.showCaption,
                    useDate: _c.useDate,
                    controller: _c.caption,
                    onShowChanged: _c.setShowCaption,
                    onUseDateChanged: _c.setUseDate,
                    onTextChanged: _c.onCaptionChanged,
                  ),
                },
              ),
              ToolRail(tool: _c.tool, onPick: _c.setTool),
            ],
          ),
        );
      },
    );
  }
}
