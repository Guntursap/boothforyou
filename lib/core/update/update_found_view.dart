import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import 'update_controller.dart';

/// Fase `found`: versi, catatan rilis, Perbarui / Nanti / Lewati. Murni.
class UpdateFoundView extends StatelessWidget {
  const UpdateFoundView({
    super.key,
    required this.state,
    required this.onDownload,
    required this.onLater,
    required this.onSkip,
  });

  final UpdateState state;
  final Future<void> Function() onDownload;
  final VoidCallback onLater;
  final Future<void> Function() onSkip;

  @override
  Widget build(BuildContext context) {
    final release = state.release;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          tr(context, 'updateAvailable'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        if (release != null) ...[
          Text(
            '${state.currentVersion} -> ${release.versionName}',
            textAlign: TextAlign.center,
          ),
          if (release.notes.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              tr(context, 'updateNotesTitle'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240),
              child: SingleChildScrollView(child: Text(release.notes)),
            ),
          ],
        ],
        const SizedBox(height: 12),
        FilledButton(
          onPressed: onDownload,
          child: Text(tr(context, 'updateAction')),
        ),
        Center(
          child: TextButton(
            onPressed: onLater,
            child: Text(tr(context, 'updateLater')),
          ),
        ),
        Center(
          child: TextButton(
            onPressed: onSkip,
            child: Text(tr(context, 'updateSkip')),
          ),
        ),
      ],
    );
  }
}
