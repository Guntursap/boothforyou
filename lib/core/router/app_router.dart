import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/catalogue/catalogue_repository.dart';
import '../../core/catalogue/models.dart';
import '../../core/env/app_env.dart';
import '../../data/providers/app_providers.dart';
import '../../features/capture/booth_screen.dart';
import '../../features/editor/editor_page.dart';
import '../../features/editor/template_picker_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/onboarding/language_screen.dart';
import '../../features/onboarding/splash_screen.dart';
import '../../features/onboarding/welcome_screen.dart';
import '../../features/preview/preview_screen.dart';
import '../../features/settings/settings_screen.dart';

/// Declarative routes mirroring the original `app_router.dart` surface:
/// /language -> /welcome -> /home, plus /new, /settings. Redirects enforce
/// the onboarding gates so no route is reachable out of order.
final routerProvider = Provider<GoRouter>((ref) {
  final done = ref.watch(onboardingDoneProvider);
  final langChosen = ref.watch(languageChosenProvider);
  return GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      final loc = state.uri.path;
      // Dev-only parity preview: never gated by onboarding.
      if (loc == '/__preview') return null;
      // Splash selalu boleh tampil; ia sendiri yang meneruskan ke
      // /language, /welcome, atau /home setelah animasi selesai.
      if (loc == '/splash') return null;
      const onboarding = ['/language', '/welcome'];
      if (!langChosen && loc != '/language') return '/language';
      if (langChosen && !done && !onboarding.contains(loc)) {
        return '/welcome';
      }
      if (done && onboarding.contains(loc)) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/__preview', builder: (_, _) => const PreviewScreen()),
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/language', builder: (_, _) => const LanguageScreen()),
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
      GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
      GoRoute(
        path: '/new',
        builder: (_, _) => Consumer(
          builder: (_, ref, _) =>
              TemplatePickerScreen(env: ref.watch(envProvider)),
        ),
      ),
      GoRoute(
        path: '/editor',
        builder: (_, state) {
          final extra = state.extra as Map<String, dynamic>;
          return EditorPage(
            env: extra['env'] as AppEnv,
            catalogue: extra['catalogue'] as Catalogue,
            template: extra['template'] as LayoutTemplate,
            projectId: extra['projectId'] as String,
          );
        },
      ),
      GoRoute(
        path: '/booth',
        builder: (_, state) {
          final frames =
              int.tryParse(state.uri.queryParameters['frames'] ?? '') ?? 4;
          return BoothScreen(frames: frames);
        },
      ),
      GoRoute(
        path: '/settings',
        builder: (_, _) => const SettingsScreen(),
        routes: [
          GoRoute(
            path: 'language',
            builder: (_, _) => const LanguageScreen(settingsMode: true),
          ),
        ],
      ),
    ],
  );
});
