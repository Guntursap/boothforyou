import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../theme/app_tokens.dart';
import 'update_controller.dart';
import 'update_dock.dart';
import 'update_dock_parts.dart';
import 'update_error_text.dart';

/// Tata letak halaman update: kartu versi + catatan rilis yang bisa di-scroll
/// di atas, dock status & tombol menempel di bawah. Murni tanpa provider/IO.
class UpdatePageView extends StatelessWidget {
  const UpdatePageView({
    super.key,
    required this.state,
    required this.onCheck,
    required this.onDownload,
    required this.onInstall,
    required this.onRetry,
    required this.onClose,
    required this.onSkip,
  });

  final UpdateState state;
  final Future<void> Function() onCheck;
  final Future<void> Function() onDownload;
  final Future<void> Function() onInstall;
  final Future<void> Function() onRetry;
  final VoidCallback onClose;
  final Future<void> Function() onSkip;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final r = state.release;
    final notes = r?.notes.trim() ?? '';
    final heading = r != null
        ? 'BoothForYou ${r.versionName}'
        : state.currentVersion.isNotEmpty
            ? 'BoothForYou ${state.currentVersion}'
            : tr(context, 'updateTitle');
    final facts = r == null
        ? ''
        : joinMeta([
            state.currentVersion.isNotEmpty
                ? '${state.currentVersion} → ${r.versionName}'
                : null,
            r.apkSize > 0 ? formatApkBytes(r.apkSize) : null,
          ]);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppTokens.pad),
            children: [
              updateCard(s, [
                Text(heading,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700)),
                if (facts.isNotEmpty) ...[
                  const SizedBox(height: AppTokens.gapS),
                  Text(facts,
                      style: TextStyle(
                          fontSize: AppTokens.fontMeta,
                          color: s.onSurfaceVariant)),
                ],
              ]),
              if (notes.isNotEmpty) ...[
                const SizedBox(height: 24),
                updateSectionLabel(s, tr(context, 'updateNotesTitle')),
                updateCard(s, [
                  Text(notes,
                      style: const TextStyle(
                          fontSize: AppTokens.fontBody, height: 1.45)),
                ]),
              ],
            ],
          ),
        ),
        Divider(height: 1, thickness: 1, color: s.outline),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.pad, vertical: 14),
            child: updateDockTransition(
              state.phase,
              UpdateDock(
                state: state, onCheck: onCheck, onDownload: onDownload,
                onInstall: onInstall, onRetry: onRetry, onClose: onClose,
                onSkip: onSkip,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
