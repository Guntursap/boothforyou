import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/catalogue/catalogue_repository.dart';
import '../../core/catalogue/models.dart';
import '../../core/image/photo_source.dart';
import '../../data/providers/app_providers.dart';
import '../../widgets/template_canvas.dart';
import '../editor/editor_controller.dart';
import 'preview_stack.dart';

/// Layout shown by the preview route.
const kPreviewLayoutId = String.fromEnvironment(
  'PREVIEW_LAYOUT',
  defaultValue: 'polaroid_1',
);

/// Zoom quadrant: 1 = top-left, 2 = top-right, 3 = bottom-left,
/// 4 = bottom-right; <= 0 = off.
const kPreviewZoom = int.fromEnvironment('PREVIEW_ZOOM', defaultValue: -1);

/// `1` renders the canvas at scale 1.0 (600 px wide, font asli) dan
/// menggulir ke band tanggal. Render test memakai font Ahem, jadi metrik
/// glyph caption (`cx`, `h`) hanya bisa dinilai di sini.
const kPreviewFull = String.fromEnvironment('PREVIEW_FULL', defaultValue: '');

/// `1` starts the canvas at full width (vertical scroll only).
const kPreviewChrome = String.fromEnvironment(
  'PREVIEW_CHROME',
  defaultValue: '',
);

/// The skin under test. Never `pickDefaultSkin`: the seasonal guess is
/// what the parity loop is measuring. `PREVIEW_SKIN=plain` measures the
/// plain dataset (`slots`) instead of `themeSlots`.
const kPreviewSkinId = String.fromEnvironment(
  'PREVIEW_SKIN',
  defaultValue: 'happy_thanksgiving',
);

/// `1` cycles every layout (sorted by id, 3 s apart) and logs
/// `[preview-all] <id>` so a batch capture can key screenshots by layout.
const kPreviewAll = String.fromEnvironment('PREVIEW_ALL', defaultValue: '');

/// Dev-only canvas preview pinned to one layout and one skin, with no
/// editor chrome, so a capture is just the canvas.
///
/// Knobs are compile-time (`--dart-define`), so layout/zoom/chrome only
/// change through a rebuild; geometry iteration is hot reload only.
class PreviewScreen extends ConsumerStatefulWidget {
  const PreviewScreen({super.key});

  @override
  ConsumerState<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends ConsumerState<PreviewScreen> {
  EditorController? _c;
  Timer? _allTimer;
  final List<LayoutTemplate> _all = [];
  int _allIndex = 0;
  bool _disposed = false;
  int? _sel = 0;
  late bool _chrome = kPreviewChrome == '1';
  ScrollController? _fullScroll;
  final GlobalKey _boundary = GlobalKey();

  void _release() {
    if (_disposed) return;
    _disposed = true;
    _allTimer?.cancel();
    _fullScroll?.dispose();
    _c?.dispose();
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  /// Sorted-by-id cycle for the batch capture. Starts on the first build
  /// that has the catalogue; every tick drops the controller so the next
  /// layout gets a fresh one.
  LayoutTemplate _allLayout(Catalogue cat) {
    if (_all.isEmpty) {
      _all.addAll(cat.templates);
      _all.sort((a, b) => a.id.compareTo(b.id));
      debugPrint('[preview-all] ${_all.first.id}');
      _allTimer = Timer.periodic(const Duration(seconds: 3), (_) {
        if (_disposed || _all.isEmpty) return;
        final old = _c;
        _c = null;
        setState(() => _allIndex = (_allIndex + 1) % _all.length);
        old?.dispose();
        debugPrint('[preview-all] ${_all[_allIndex].id}');
      });
    }
    return _all[_allIndex];
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black,
      child: SafeArea(
        bottom: false,
        child: ref
            .watch(catalogueProvider)
            .when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('catalogue: $e')),
              data: (cat) => _loaded(cat),
            ),
      ),
    );
  }

  Widget _loaded(Catalogue cat) {
    final t = kPreviewAll == '1'
        ? _allLayout(cat)
        : cat.templateById(kPreviewLayoutId);
    final skin = cat.skinById(kPreviewSkinId);
    if (t == null || skin == null) {
      return Center(child: Text('unknown layout: $kPreviewLayoutId'));
    }
    _c ??= EditorController(catalogue: cat, template: t, initialSkin: skin);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: () => setState(() => _sel = null),
      child: Column(
        children: [
          Expanded(
            child: LayoutBuilder(builder: (_, box) => _viewport(_c!, t, box)),
          ),
          PreviewToggleButton(chrome: _chrome, onTap: _toggleChrome),
        ],
      ),
    );
  }

  Widget _viewport(EditorController c, LayoutTemplate t, BoxConstraints box) {
    // Same breathing room as the editor viewport (20 px each side,
    // 26 px top and bottom).
    if (kPreviewFull == '1') {
      // Kanvas 1:1 melebihi layar; scroll awal menaruh band tanggal di
      // layar supaya glyph-nya bisa dibandingkan dengan capture app asli.
      final ctl = _fullScroll ??= ScrollController(
        initialScrollOffset: math.max(0.0, t.canvasH - 520),
      );
      return SingleChildScrollView(
        controller: ctl,
        child: Center(
          child: RepaintBoundary(
            key: _boundary,
            child: _canvas(c, t, t.canvasW),
          ),
        ),
      );
    }
    final vpw = box.maxWidth - 40;
    final vph = box.maxHeight.isFinite ? box.maxHeight - 52 : double.infinity;
    var s = math.min(vpw / t.canvasW, vph / t.canvasH).clamp(0.05, 4.0);
    if (_chrome) s = 1.0;
    if (kPreviewZoom > 0 && _sel == kPreviewZoom) return _zoom(c, t, s);
    return SingleChildScrollView(
      child: Center(
        child: RepaintBoundary(
          key: _boundary,
          child: _canvas(c, t, t.canvasW * s),
        ),
      ),
    );
  }

  Widget _zoom(EditorController c, LayoutTemplate t, double s) {
    final zw = t.canvasW * s * 4;
    final zh = t.canvasH * s * 4;
    final ox = kPreviewZoom == 2 || kPreviewZoom == 4 ? 0.5 : 0.0;
    final oy = kPreviewZoom == 3 || kPreviewZoom == 4 ? 0.5 : 0.0;
    return ClipRect(
      child: Stack(
        children: [
          Positioned(
            left: -ox * zw,
            top: -oy * zh,
            child: RepaintBoundary(key: _boundary, child: _canvas(c, t, zw)),
          ),
          const Positioned.fill(child: PreviewQuadrantLabels()),
        ],
      ),
    );
  }

  Widget _canvas(EditorController c, LayoutTemplate t, double displayWidth) {
    return TemplateCanvas(
      layout: t,
      skin: c.skin,
      photos: [
        for (final f in c.photos) f == null ? null : PhotoSource.file(f),
      ],
      // Empty slots keep their skin chrome: the reference capture is the
      // "Belum ada foto" state, frame and plus included.
      hideChrome: false,
      selectedSlot: null,
      onSlotTap: null,
      captionText: c.captionText(
        DateTime.now(),
        locale: Localizations.localeOf(context).languageCode,
      ),
      filters: [for (var i = 0; i < t.slots.length; i++) c.slotFilter(i)],
      adjusts: [for (var i = 0; i < t.slots.length; i++) c.slotAdjust(i)],
      mirrored: [for (var i = 0; i < t.slots.length; i++) c.slotMirrored(i)],
      displayWidth: displayWidth,
    );
  }

  void _toggleChrome() {
    setState(() => _chrome = !_chrome);
    SystemChrome.setEnabledSystemUIMode(
      _chrome ? SystemUiMode.edgeToEdge : SystemUiMode.immersive,
    );
  }
}
