import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import 'update_controller.dart';
import 'update_error_text.dart';
import 'update_found_view.dart';
import 'update_installing_row.dart';

/// Isi sheet per phase; murni. Fase `found` ada di [UpdateFoundView].
class UpdatePhaseBody extends StatelessWidget {
  const UpdatePhaseBody({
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
    if (state.phase == UpdatePhase.found) {
      return UpdateFoundView(
        state: state,
        onDownload: onDownload,
        onLater: onLater,
        onSkip: onSkip,
      );
    }
    final later = Center(
      child: TextButton(
        onPressed: onLater,
        child: Text(tr(context, 'updateLater')),
      ),
    );
    final children = switch (state.phase) {
      UpdatePhase.installing => [const UpdateInstallingRow()],
      UpdatePhase.downloading => [
          LinearProgressIndicator(
            value: state.total > 0 ? state.received / state.total : null,
          ),
          const SizedBox(height: 12),
          Text(
            tr(context, 'updateDownloading')
                .replaceAll('{percent}', '${state.percent}'),
            textAlign: TextAlign.center,
          ),
          later,
        ],
      UpdatePhase.ready => [
          FilledButton(
            onPressed: onInstall,
            child: Text(tr(context, 'updateInstall')),
          ),
          later,
        ],
      UpdatePhase.failed => [
          Text(updateErrorText(context, state.error),
              textAlign: TextAlign.center),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: onRetry,
            child: Text(tr(context, 'updateRetry')),
          ),
          later,
        ],
      UpdatePhase.installed => [
          Text(tr(context, 'updateInstalled'), textAlign: TextAlign.center),
          later,
        ],
      UpdatePhase.upToDate => [
          Text(tr(context, 'updateUpToDate'), textAlign: TextAlign.center),
          later,
        ],
      UpdatePhase.checking => [
          Text(tr(context, 'updateChecking'), textAlign: TextAlign.center),
          later,
        ],
      UpdatePhase.idle || UpdatePhase.found => [
          Text(tr(context, 'updateCheck'), textAlign: TextAlign.center),
          later,
        ],
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}
