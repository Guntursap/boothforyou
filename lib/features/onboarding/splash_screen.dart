import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers/app_providers.dart';
import 'splash_logo.dart';
import 'splash_strips.dart';

/// Layar pembuka beranimasi: logo pop-in, strip film melayang,
/// lalu pindah ke /language, /welcome, atau /home.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _logo;
  late final Animation<double> _word;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: _total)..forward();
    _logo = CurvedAnimation(
      parent: _c,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOutBack),
    );
    _word = CurvedAnimation(
      parent: _c,
      curve: const Interval(0.35, 0.6, curve: Curves.easeOut),
    );
    Future.delayed(_total, _go);
  }

  static const _total = Duration(milliseconds: 2600);

  void _go() {
    if (!mounted) return;
    if (!ref.read(languageChosenProvider)) {
      context.go('/language');
    } else if (!ref.read(onboardingDoneProvider)) {
      context.go('/welcome');
    } else {
      context.go('/home');
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Theme.of(context).colorScheme.surface,
              Theme.of(context).colorScheme.surfaceContainerHighest,
            ],
          ),
        ),
        child: Stack(
          children: [
            SplashStrips(progress: _c),
            SplashLogo(logo: _logo, word: _word),
          ],
        ),
      ),
    );
  }
}
