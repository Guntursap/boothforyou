import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_tokens.dart';
import '../../data/providers/app_providers.dart';
import '../../l10n/strings.dart';
import '../../widgets/strip_thumb.dart';
import '../../widgets/ui/library_glowing_button.dart';
import 'welcome_dots.dart';
import 'welcome_hero.dart';
import 'welcome_page_text.dart';
import 'welcome_strip_carousel.dart';

/// 4-page welcome pager. Copy is verbatim from the original app;
/// artwork: hero brand transparan (idle float) + pita strip template
/// yang mengalir pelan, dengan judul blur-in.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  static const _pages = [
    ('w1t', 'w1s'),
    ('w2t', 'w2s'),
    ('w3t', 'w3s'),
    ('w4t', 'w4s'),
  ];

  int _index = 0;

  Future<void> _next() async {
    if (_index < _pages.length - 1) {
      setState(() => _index++);
      return;
    }
    await ref.read(prefsServiceProvider).setOnboardingDone();
    ref.read(onboardingDoneProvider.notifier).value = true;
    if (mounted) context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final (titleKey, subKey) = _pages[_index];
    final last = _index == _pages.length - 1;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.7),
                  radius: 0.9,
                  colors: [
                    scheme.primary.withValues(alpha: 0.12),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppTokens.pad),
              child: Column(
                children: [
                  const Spacer(flex: 2),
                  const WelcomeHero(),
                  const SizedBox(height: 24),
                  WelcomePageText(
                    index: _index,
                    titleKey: titleKey,
                    subKey: subKey,
                  ),
                  const SizedBox(height: 20),
                  const WelcomeStripCarousel(),
                  const Spacer(flex: 3),
                  WelcomeDots(count: _pages.length, index: _index),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _next,
                    child: Text(tr(context, last ? 'mulai' : 'lanjut')),
                  ),
                ],
              ),
              SizedBox(height: 20),
              LibraryGlowingButton(
                label: tr(context, last ? 'mulai' : 'lanjut'),
                onPressed: _next,
              ),
            ],
            ),
          ),
        ],
      ),
    );
  }
}
