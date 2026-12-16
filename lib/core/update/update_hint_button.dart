import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../theme/app_tokens.dart';
import 'update_controller.dart';
import 'update_page.dart';

/// Tombol pintas di AppBar Home saat update tersedia / sedang diunduh / siap;
/// saat mengunduh tampilkan ring progres melingkar di sekitar panah.
class UpdateHintButton extends ConsumerWidget {
  const UpdateHintButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(appUpdateSupportedProvider)) return const SizedBox.shrink();
    final state = ref.watch(appUpdateControllerProvider);
    final phase = state.phase;
    final visible = phase == UpdatePhase.found ||
        phase == UpdatePhase.downloading ||
        phase == UpdatePhase.ready;
    final s = Theme.of(context).colorScheme;
    final icon = phase == UpdatePhase.downloading
        ? SizedBox(
            width: 24,
            height: 24,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  strokeWidth: 2,
                  backgroundColor: s.outline,
                  color: s.primary,
                  value: state.total > 0 ? state.received / state.total : null,
                ),
                Icon(Icons.arrow_downward_rounded, size: 13, color: s.primary),
              ],
            ),
          )
        : const Icon(Icons.download_rounded);
    return AnimatedSwitcher(
      duration: AppTokens.motionFast,
      child: !visible
          ? const SizedBox.shrink()
          : IconButton(
              key: ValueKey(phase == UpdatePhase.downloading),
              icon: icon,
              color: s.primary,
              tooltip: tr(context, 'updateTitle'),
              onPressed: () => openUpdatePage(context, auto: true),
            ),
    );
  }
}
