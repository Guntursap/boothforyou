import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';

/// Baris spinner + label saat APK sedang diserahkan ke Android installer.
class UpdateInstallingRow extends StatelessWidget {
  const UpdateInstallingRow({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(tr(context, 'updateInstall'))),
      ],
    );
  }
}
