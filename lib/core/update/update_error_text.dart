import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import 'update_models.dart';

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
