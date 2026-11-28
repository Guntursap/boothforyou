import 'package:flutter/material.dart';
import 'package:gal/gal.dart';

import '../../data/models/export_preset.dart';
import '../../l10n/strings.dart';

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: scheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          ListTile(
            leading: Icon(Icons.print_outlined,
                color: Theme.of(context).colorScheme.primary),
            title: Text(tr(context, 'printSize')),
            onTap: () {
              Navigator.pop(context);
              Printing.layoutPdf(onLayout: (_) async => bytes);
            },
          ),
          ListTile(
            leading: Icon(Icons.save_alt_outlined,
                color: Theme.of(context).colorScheme.primary),
            title: Text(tr(context, 'saveGallery')),
            onTap: () async {
              Navigator.pop(context);
              try {
                await Gal.putImage(file.path);
                if (context.mounted) {
                  await showExportSuccessDialog(context);
                }
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content:
                              Text(tr(context, 'saveFail'))));
                }
              }
            },
          ),
          if (debugOverlay)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                  'export ${ms}ms · ${bytes.length}B',
                  style: TextStyle(fontSize: 12)),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showExportSuccessDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
      title: Text(tr(context, 'savedTitle')),
      content: Text(
        tr(context, 'savedSub'),
        style:
            TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
      actions: [
        FilledButton(
          style: FilledButton.styleFrom(
              minimumSize: const Size(0, 44)),
          onPressed: () => Navigator.pop(context),
          child: Text(tr(context, 'ok')),
        ),
      ],
    ),
  );
}
