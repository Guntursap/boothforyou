import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../widgets/ui/library_glowing_button.dart';
import 'welcome_badge.dart';
import 'welcome_page_text.dart';

/// Badge + judul + CTA di atas animasi ring. Semuanya baru muncul saat
/// ring mendarat ([progress] ≥ 0.85), seperti rujukan: selama helix dan
/// terowongan layar hanya berisi kartu dan angka.
class WelcomeChrome extends StatelessWidget {
  final double progress;
  final VoidCallback onStart;

  const WelcomeChrome({
    super.key,
    required this.progress,
    required this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    final ui = ((progress - 0.85) / 0.12).clamp(0.0, 1.0);
    return Column(
      children: [
        Opacity(
          opacity: ui,
          child: IgnorePointer(ignoring: ui == 0, child: const WelcomeBadge()),
        ),
        const SizedBox(height: 16),
        Opacity(
          opacity: ui,
          child: IgnorePointer(
            ignoring: ui == 0,
            child: const WelcomePageText(
              index: 0,
              titleKey: 'w1t',
              subKey: 'w1s',
            ),
          ),
        ),
        const Spacer(),
        Opacity(
          opacity: ui,
          child: LibraryGlowingButton(
            label: tr(context, 'mulai'),
            borderRadius: BorderRadius.circular(28),
            // Abu-abu dulu, aktif setelah animasi benar-benar mendarat.
            onPressed: ui > 0.92 ? onStart : null,
          ),
        ),
      ],
    );
  }
}
