import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import 'update_controller.dart';
import 'update_page_view.dart';

/// Buka halaman update. [auto] true = dipicu cek otomatis Home (jangan cek
/// ulang); false = dari Settings, cek manual bila belum ada hasil.
Future<void> openUpdatePage(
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
  await Navigator.of(context).push<void>(
    MaterialPageRoute<void>(builder: (_) => const UpdatePage()),
  );
}

/// Halaman penuh pembaruan aplikasi (wiring provider untuk [UpdatePageView]).
class UpdatePage extends ConsumerWidget {
  const UpdatePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appUpdateControllerProvider);
    final controller = ref.read(appUpdateControllerProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'updateTitle'))),
      body: UpdatePageView(
        state: state,
        onCheck: controller.check,
        onDownload: () async {
          await controller.download();
          if (!context.mounted) return;
          if (ref.read(appUpdateControllerProvider).phase ==
              UpdatePhase.ready) {
            await controller.install();
          }
        },
        onInstall: controller.install,
        onRetry: controller.retry,
        onClose: () => Navigator.of(context).pop(),
        onSkip: () async {
          await controller.skip();
          if (context.mounted) Navigator.of(context).pop();
        },
      ),
    );
  }
}
