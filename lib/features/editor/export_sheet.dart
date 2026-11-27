import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../l10n/strings.dart';

/// Export bottom sheet + success dialog, mirroring `export_sheet.dart`
/// and `export_success_dialog.dart`.
Future<void> showExportSheet(
  BuildContext context,
  File file,
  Uint8List bytes,
  int ms, {
  bool debugOverlay = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (_) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading:
                Icon(Icons.share, color: Theme.of(context).colorScheme.primary),
            title: Text(tr(context, 'share')),
            onTap: () async {
              Navigator.pop(context);
              await SharePlus.instance.share(
                  ShareParams(files: [XFile(file.path)]));
            },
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
        ],
      ),
    ),
  );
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
