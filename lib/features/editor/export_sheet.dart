import 'package:material_ui/material_ui.dart';
import 'package:gal/gal.dart';

import '../../l10n/strings.dart';
import 'export/export_sheet_body.dart';

/// Export options bottom sheet mirroring the original:
/// warning when empty, FORMAT (JPG/PNG), UKURAN (4 sizes), Simpan.
/// Returns the chosen (format, sizeId), or null when dismissed.
Future<({String format, String sizeId})?> showExportOptions(
  BuildContext context, {
  required bool empty,
  required String format,
  required String sizeId,
  required int canvasLongest,
}) {
  return showModalBottomSheet<({String format, String sizeId})>(
    context: context,
    isScrollControlled: true,
    builder: (_) => SafeArea(
      child: _ExportOptionsSheet(
        empty: empty,
        format: format,
        sizeId: sizeId,
        canvasLongest: canvasLongest,
      ),
    ),
  );
}

class _ExportOptionsSheet extends StatefulWidget {
  final bool empty;
  final String format;
  final String sizeId;
  final int canvasLongest;

  const _ExportOptionsSheet({
    required this.empty,
    required this.format,
    required this.sizeId,
    required this.canvasLongest,
  });

  @override
  State<_ExportOptionsSheet> createState() => _ExportOptionsSheetState();
}

class _ExportOptionsSheetState extends State<_ExportOptionsSheet> {
  late String _format;
  late String _sizeId;

  @override
  void initState() {
    super.initState();
    _format = widget.format;
    _sizeId = widget.sizeId;
  }

  @override
  Widget build(BuildContext context) {
    return ExportSheetBody(
      empty: widget.empty,
      format: _format,
      sizeId: _sizeId,
      canvasLongest: widget.canvasLongest,
      onFormat: (f) => setState(() => _format = f),
      onSize: (s) => setState(() => _sizeId = s),
      onSave: () => Navigator.pop(context, (
        format: _format,
        sizeId: _sizeId,
      )),
    );
  }
}

/// Saves a rendered export file to the gallery, then shows the
/// success dialog. Returns true when saved.
Future<bool> saveExportToGallery(BuildContext context, String filePath) async {
  try {
    await Gal.putImage(filePath);
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr(context, 'saveFail'))));
    }
    return false;
  }
  if (context.mounted) {
    await showExportSuccessDialog(context);
  }
  return true;
}

Future<void> showExportSuccessDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
      title: Text(tr(context, 'savedTitle')),
      content: Text(
        tr(context, 'savedSub'),
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr(context, 'ok')),
        ),
      ],
    ),
  );
}
