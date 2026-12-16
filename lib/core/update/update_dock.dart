import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../theme/app_tokens.dart';
import 'update_controller.dart';
import 'update_dock_parts.dart';
import 'update_error_text.dart';
import 'update_progress_bar.dart';

/// Dock bawah halaman update: status rata kiri + tombol aksi (maks 2 sebaris).
class UpdateDock extends StatelessWidget {
  const UpdateDock({
    super.key,
    required this.state,
    required this.onCheck, required this.onDownload, required this.onInstall,
    required this.onRetry, required this.onClose, required this.onSkip,
  });

  final UpdateState state;
  final VoidCallback onCheck, onDownload, onInstall, onRetry, onClose, onSkip;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final items = switch (state.phase) {
      UpdatePhase.found => [
          updateButtonRow(
            updatePrimaryButton(tr(context, 'updateAction'), onDownload),
            updateTonalButton(s, tr(context, 'updateLater'), onClose),
          ),
          const SizedBox(height: 10),
          updateTonalButton(s, tr(context, 'updateSkip'), onSkip),
        ],
      UpdatePhase.downloading => [
          updatePercentHeading(tr(context, 'updateDownloading'), state.percent),
          const SizedBox(height: AppTokens.gap),
          UpdateProgressBar(
              value: state.total > 0 ? state.received / state.total : null),
          if (state.total > 0) ...[
            const SizedBox(height: 6),
            Text(
              '${formatApkBytes(state.received)} / ${formatApkBytes(state.total)}',
              style: TextStyle(
                fontSize: AppTokens.fontMeta, color: s.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
          const SizedBox(height: 12),
          updateTonalButton(s, tr(context, 'close'), onClose),
        ],
      UpdatePhase.ready => [
          updateButtonRow(
            updatePrimaryButton(tr(context, 'updateInstall'), onInstall),
            updateTonalButton(s, tr(context, 'updateLater'), onClose),
          ),
        ],
      UpdatePhase.installing => [
          updateDockHeading(tr(context, 'updateInstall')),
          const SizedBox(height: 10),
          const UpdateProgressBar(),
        ],
      UpdatePhase.installed => [
          updateDockHeading(tr(context, 'updateInstalled')),
          const SizedBox(height: 12),
          updatePrimaryButton(tr(context, 'close'), onClose),
        ],
      UpdatePhase.upToDate => [
          updateDockHeading(tr(context, 'updateUpToDate')),
          const SizedBox(height: 12),
          updatePrimaryButton(tr(context, 'updateCheck'), onCheck),
        ],
      UpdatePhase.checking => [
          updateDockHeading(tr(context, 'updateChecking')),
          const SizedBox(height: 10),
          const UpdateProgressBar(),
        ],
      UpdatePhase.failed => [
          updateDockHeading(updateErrorText(context, state.error),
              color: s.error),
          const SizedBox(height: 12),
          updateButtonRow(
            updatePrimaryButton(tr(context, 'updateRetry'), onRetry),
            updateTonalButton(s, tr(context, 'updateLater'), onClose),
          ),
        ],
      UpdatePhase.idle => [
          updatePrimaryButton(tr(context, 'updateCheck'), onCheck),
        ],
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: items,
    );
  }
}
