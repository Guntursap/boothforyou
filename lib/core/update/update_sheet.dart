import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'update_controller.dart';
import 'update_sheet_view.dart';

/// Buka sheet update. [auto] true = dipicu cek otomatis Home (jangan cek
/// ulang); false = dari Settings, cek manual bila belum ada hasil.
Future<void> showUpdateSheet(
  BuildContext context, {
  required bool auto,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  if (!auto) {
    final phase = container.read(appUpdateControllerProvider).phase;
    if (phase == UpdatePhase.idle || phase == UpdatePhase.upToDate) {
      container.read(appUpdateControllerProvider.notifier).check();
    }
  }
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const UpdateSheet(),
  );
}

/// Wiring provider untuk [UpdateSheetView].
class UpdateSheet extends ConsumerWidget {
  const UpdateSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appUpdateControllerProvider);
    final controller = ref.read(appUpdateControllerProvider.notifier);
    return SafeArea(
      child: UpdateSheetView(
        state: state,
        onDownload: () async {
          await controller.download();
          // Sheet ditutup saat download -> jangan pasang otomatis; user
          // membuka Settings dan menekan "Pasang".
          if (!context.mounted) return;
          if (ref.read(appUpdateControllerProvider).phase ==
              UpdatePhase.ready) {
            await controller.install();
          }
        },
        onInstall: controller.install,
        onRetry: controller.retry,
        onLater: () => Navigator.of(context).pop(),
        onSkip: () async {
          await controller.skip();
          if (context.mounted) Navigator.of(context).pop();
        },
      ),
    );
  }
}
