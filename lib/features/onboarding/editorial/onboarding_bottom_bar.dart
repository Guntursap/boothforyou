import 'package:material_ui/material_ui.dart';

import '../../../l10n/strings.dart';
import 'editorial_button.dart';
import 'editorial_dots.dart';
import 'editorial_tokens.dart';

/// Bar bawah onboarding: Lanjut kiri + dots kanan (layar 1-2), Mulai
/// tengah lebar + dots kanan (layar terakhir). Posisi tombol sama antar
/// layar karena bar dipakai di luar PageView.
class OnboardingBottomBar extends StatelessWidget {
  final int index;
  final int count;
  final VoidCallback onNext;

  const OnboardingBottomBar({
    super.key,
    required this.index,
    required this.count,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final last = index == count - 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        EditorialTokens.pad,
        0,
        EditorialTokens.pad,
        24,
      ),
      child: SizedBox(
        height: 52,
        child: last
            ? Stack(
                alignment: Alignment.center,
                children: [
                  EditorialButton(
                    label: tr(context, 'mulai'),
                    onPressed: onNext,
                    wide: true,
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: EditorialDots(count: count, index: index),
                  ),
                ],
              )
            : Row(
                children: [
                  EditorialButton(
                    label: tr(context, 'obNext'),
                    onPressed: onNext,
                  ),
                  const Spacer(),
                  EditorialDots(count: count, index: index),
                ],
              ),
      ),
    );
  }
}
