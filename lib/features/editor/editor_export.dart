import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image/image.dart' as imglib;
import 'package:in_app_review/in_app_review.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/export/strip_exporter.dart';
import '../../data/models/export_preset.dart';
import '../../data/services/preferences_service.dart';
import 'editor_controller.dart';
import 'export_sheet.dart';

/// Export pipeline: options sheet, JPEG/PNG conversion, temp file,
/// gallery save, export counter and review prompt.
///
/// UI-only concerns (busy state, project sync) stay with the page and
/// arrive as callbacks.
Future<void> exportEditor({
  required BuildContext context,
  required EditorController controller,
  required GlobalKey boundaryKey,
  required PreferencesService prefs,
  required ValueChanged<bool> onExportingChanged,
  required Future<void> Function() onExported,
}) async {
  final layout = controller.layout;
  final longest = layout.canvasW > layout.canvasH
      ? layout.canvasW
      : layout.canvasH;
  final choice = await showExportOptions(
    context,
    empty: controller.filledCount == 0,
    format: prefs.exportFormat,
    sizeId: prefs.exportSize,
    canvasLongest: longest.round(),
  );
  if (choice == null || !context.mounted) return;
  await prefs.setExportFormat(choice.format);
  await prefs.setExportSize(choice.sizeId);
  final preset = ExportPreset.resolve(choice.sizeId);
  // Hide the selection ring so it never lands in the export.
  controller.clearSelection();
  onExportingChanged(true);
  // Let one frame settle without chrome before capture.
  await Future<void>.delayed(const Duration(milliseconds: 120));
  if (!context.mounted) return;
  controller.setBusy(true);
  try {
    final maxEdge = preset.edgeFor(longest.round());
    final raw = await StripExporter.capture(boundaryKey, maxEdge: maxEdge);
    if (raw == null) throw StateError('render null');
    final Uint8List bytes;
    final String ext;
    switch (choice.format) {
      case 'jpg':
        final img = imglib.decodeImage(raw);
        if (img == null) throw StateError('decode null');
        bytes = Uint8List.fromList(imglib.encodeJpg(img, quality: 90));
        ext = 'jpg';
      case 'webp':
        final img = imglib.decodeImage(raw);
        if (img == null) throw StateError('decode null');
        bytes = Uint8List.fromList(
          imglib.encodeWebP(img, lossless: false, quality: 90),
        );
        ext = 'webp';
      default:
        bytes = raw;
        ext = 'png';
    }
    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/boothforyou_${layout.id}_${DateTime.now().millisecondsSinceEpoch}.$ext',
    );
    await file.writeAsBytes(bytes);
    if (!context.mounted) return;
    await saveExportToGallery(context, file.path);
    if (!context.mounted) return;
    await prefs.bumpExportCount();
    await onExported();
    if (prefs.exportCount == 3) {
      try {
        final review = InAppReview.instance;
        if (await review.isAvailable()) {
          await review.requestReview();
        }
      } catch (_) {}
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Export gagal: $e')));
    }
  } finally {
    if (context.mounted) {
      controller.setBusy(false);
      onExportingChanged(false);
    }
  }
}
