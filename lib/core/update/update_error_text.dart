import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import 'update_models.dart';

/// Format ukuran byte singkat (`200 B`, `977 KB`, `48.2 MB`).
String formatApkBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

/// Gabung potongan teks non-kosong dengan ` · `.
String joinMeta(List<String?> parts) =>
    parts.whereType<String>().where((s) => s.isNotEmpty).join(' · ');

/// Teks error terlocalisasi untuk baris Settings dan sheet.
String updateErrorText(BuildContext context, UpdateError? error) =>
    switch (error) {
      UpdateError.network => tr(context, 'updateErrorNetwork'),
      UpdateError.checksum => tr(context, 'updateErrorChecksum'),
      UpdateError.invalidApk => tr(context, 'updateErrorInvalid'),
      UpdateError.permissionDenied => tr(context, 'updatePermissionDenied'),
      UpdateError.installFailed || UpdateError.storage =>
        tr(context, 'updateErrorInstall'),
      _ => tr(context, 'updateErrorGeneric'),
    };
