import 'package:material_ui/material_ui.dart';

import 'update_controller.dart';
import 'update_sheet_body.dart';

/// Isi sheet update; murni, tanpa provider/IO. Semua tombol lewat callback.
class UpdateSheetView extends StatelessWidget {
  const UpdateSheetView({
    super.key,
    required this.state,
    required this.onDownload,
    required this.onInstall,
    required this.onRetry,
    required this.onLater,
    required this.onSkip,
  });

  final UpdateState state;
  final Future<void> Function() onDownload;
  final Future<void> Function() onInstall;
  final Future<void> Function() onRetry;
  final VoidCallback onLater;
  final Future<void> Function() onSkip;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: UpdatePhaseBody(
        state: state,
        onDownload: onDownload,
        onInstall: onInstall,
        onRetry: onRetry,
        onLater: onLater,
        onSkip: onSkip,
      ),
    );
  }
}
