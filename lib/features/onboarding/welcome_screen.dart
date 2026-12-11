import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/catalogue/models.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/providers/app_providers.dart';
import '../../l10n/strings.dart';
import '../../widgets/ui/library_glowing_button.dart';
import 'welcome_page_text.dart';
import 'welcome_ring.dart';

/// Welcome satu layar ala RoamReel: animasi ring memenuhi layar, judul di
/// atas, satu CTA pill `Mulai`. Tap ring memutar ulang intro.
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  Future<void> _start(BuildContext context, WidgetRef ref) async {
    await ref.read(prefsServiceProvider).setOnboardingDone();
    ref.read(onboardingDoneProvider.notifier).value = true;
    if (context.mounted) context.go('/home');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final templates =
        ref.watch(catalogueProvider).asData?.value.templates ??
            const <LayoutTemplate>[];
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.4),
                  radius: 0.9,
                  colors: [
                    scheme.primary.withValues(alpha: 0.10),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: WelcomeRing(
              key: const ValueKey('welcomeRing'),
              templates: templates,
            ),
          ),
          // Scrim: teks dan CTA tetap terbaca di atas kartu yang lewat.
          _Scrim(alignment: Alignment.topCenter, color: scheme.surface),
          _Scrim(alignment: Alignment.bottomCenter, color: scheme.surface),
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 28),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.pad,
                  ),
                  child: const WelcomePageText(
                    index: 0,
                    titleKey: 'w1t',
                    subKey: 'w1s',
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.pad,
                  ),
                  child: LibraryGlowingButton(
                    label: tr(context, 'mulai'),
                    borderRadius: BorderRadius.circular(28),
                    onPressed: () => _start(context, ref),
                  ),
                ),
                const SizedBox(height: AppTokens.pad),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Gradient surface → transparan di tepi layar; tidak menangkap sentuhan.
class _Scrim extends StatelessWidget {
  final Alignment alignment;
  final Color color;

  const _Scrim({required this.alignment, required this.color});

  @override
  Widget build(BuildContext context) {
    final top = alignment == Alignment.topCenter;
    return Positioned(
      top: top ? 0 : null,
      bottom: top ? null : 0,
      left: 0,
      right: 0,
      height: top ? 260 : 200,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: top ? Alignment.topCenter : Alignment.bottomCenter,
              end: top ? Alignment.bottomCenter : Alignment.topCenter,
              colors: [color, color.withValues(alpha: 0)],
            ),
          ),
        ),
      ),
    );
  }
}
