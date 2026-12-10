import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_tokens.dart';
import '../../data/providers/app_providers.dart';
import '../../l10n/strings.dart';
import '../../widgets/strip_thumb.dart';
import '../../widgets/ui/library_glowing_button.dart';

/// 4-page welcome pager. Copy is verbatim from the original app;
/// artwork renders real bundled templates as preview cards.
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
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.pad),
          child: Column(
            children: [
              Spacer(flex: 2),
              _WelcomeArt(index: _index),
              SizedBox(height: 32),
              Text(
                tr(context, titleKey),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              SizedBox(height: 12),
              Text(
                tr(context, subKey),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              Spacer(flex: 3),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _pages.length; i++)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _index ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _index
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.outline,
                        borderRadius: BorderRadius.circular(4),
                      ),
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
      ),
    );
  }
}

/// Bundled template rendered as the page illustration.
class _WelcomeArt extends ConsumerWidget {
  final int index;
  const _WelcomeArt({required this.index});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      width: 220,
      height: 220,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(32),
      ),
      clipBehavior: Clip.antiAlias,
      child: FittedBox(
        fit: BoxFit.cover,
        child: Builder(
          builder: (_) {
            final templates = ref
                    .watch(catalogueProvider)
                    .asData
                    ?.value
                    .templates ??
                const [];
            if (templates.isEmpty) {
              return SizedBox(
                  width: 200,
                  height: 200,
                  child: Icon(Icons.photo_library_outlined,
                      size: 110,
                      color: Theme.of(context)
                          .colorScheme
                          .primary));
            }
            final t = templates[index % templates.length];
            return StripThumb(
                template: t,
                width: 200,
                mode: StripThumbMode.dressed);
          },
        ),
      ),
    );
  }
}
