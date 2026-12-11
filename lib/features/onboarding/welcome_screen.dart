import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_tokens.dart';
import '../../data/providers/app_providers.dart';
import 'ring_art.dart';
import 'welcome_chrome.dart';
import 'welcome_ring.dart';
import 'welcome_scrim.dart';

/// Welcome satu layar ala RoamReel: ring memenuhi kolom tengah (maks
/// 480 px), badge + judul + CTA muncul saat ring mendarat.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  final _progress = ValueNotifier<double>(0);

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    await ref.read(prefsServiceProvider).setOnboardingDone();
    ref.read(onboardingDoneProvider.notifier).value = true;
    if (mounted) context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final catalogue = ref.watch(catalogueProvider).asData?.value;
    final faces = catalogue == null
        ? const <RingFace>[]
        : ringFaces(catalogue);
    final count = catalogue?.templates.length ?? 0;
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, c) {
          // Desktop: kolom konten terbatas; radius ring ikut lebar kolom.
          final colW = math.min(c.maxWidth, 480.0);
          return Stack(
            children: [
              Positioned.fill(
                child: WelcomeBackdrop(color: scheme.primary),
              ),
              Positioned(
                left: (c.maxWidth - colW) / 2,
                width: colW,
                top: 0,
                bottom: 0,
                child: WelcomeRing(
                  key: const ValueKey('welcomeRing'),
                  faces: faces,
                  count: count,
                  progressListen: _progress,
                ),
              ),
              WelcomeScrimLayer(progress: _progress, color: scheme.surface),
              Positioned(
                left: (c.maxWidth - colW) / 2,
                width: colW,
                top: 0,
                bottom: 0,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.pad,
                      vertical: AppTokens.pad,
                    ),
                    child: ValueListenableBuilder<double>(
                      valueListenable: _progress,
                      builder: (context, p, _) => WelcomeChrome(
                        progress: p,
                        onStart: _start,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
