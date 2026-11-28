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
import '../../core/image/photo_source.dart';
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

  @override
  void initState() {
    super.initState();
    _c = EditorController(
      catalogue: widget.catalogue,
      template: widget.template,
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

  Future<void> _export() async {
    if (_c.filledCount == 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr(context, 'fillFirst'))));
      return;
    }
    _c.setBusy(true);
    final started = DateTime.now();
    try {
      final prefs = ref.read(prefsServiceProvider);
      final preset = ExportPreset.resolve(prefs.exportSize);
      final useJpg = prefs.exportFormat == 'jpg';
      final longest = _c.layout.canvasW > _c.layout.canvasH
          ? _c.layout.canvasW
          : _c.layout.canvasH;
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
      final ms = DateTime.now().difference(started).inMilliseconds;
      if (!mounted) return;
      await showExportSheet(
        context,
        file,
        bytes,
        ms,
        debugOverlay: widget.env.debugOverlay,
      );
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
      if (mounted) _c.setBusy(false);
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
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _projectName(projects),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 17),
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
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: () async {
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
              ),
              IconButton(
                icon: const Icon(Icons.undo_outlined),
                onPressed: _c.canUndo
                    ? () {
                        _c.undo();
                        _syncProjectPhotos();
                      }
                    : null,
              ),
              Padding(
                padding: const EdgeInsets.only(right: 8, top: 6, bottom: 6),
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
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
                              layout: _c.layout,
                              skin: _c.skin,
                              filter: _c.filter,
                              adjust: _c.adjust,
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
                    skins: widget.catalogue.skins,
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
                  ),
                  EditorTool.filter => FilterPanel(
                    filters: widget.catalogue.filters,
                    activeId: _c.filter.id,
                    hasSelection: _c.hasSelection,
                    onPick: _c.pickFilter,
                  ),
                  EditorTool.atur => AdjustPanel(
                    adjust: _c.adjust,
                    hasSelection: _c.hasSelection,
                    onChanged: _c.setAdjust,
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
