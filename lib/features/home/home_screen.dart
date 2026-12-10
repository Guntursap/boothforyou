import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../components/empty_state.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/providers/app_providers.dart';
import '../../data/repositories/project_repository.dart';
import '../../l10n/strings.dart';
import '../../widgets/ui/library_glowing_fab.dart';
import 'event_promo.dart';
import 'widgets/empty_illustration.dart';
import 'widgets/project_grid.dart';

/// Project home: title + settings shortcut, project list (or the empty
/// state), "Proyek baru" entry points. The FAB only shows with projects;
/// the empty state carries its own "Proyek baru" button.
/// Shows the active-event promo sheet once per event (like the original).
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _promoArmed = true;

  @override
  Widget build(BuildContext context) {
    final env = ref.watch(envProvider);
    final projects = ref.watch(projectsProvider);
    final catalogue = ref.watch(catalogueProvider).asData?.value;
    final event = catalogue?.activeEvent(DateTime.now());
    if (_promoArmed && event != null) {
      _promoArmed = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        maybeShowEventPromo(context, event, ref.read(prefsServiceProvider));
      });
    }
    return Scaffold(
      floatingActionButton: projects.isEmpty
          ? null
          : LibraryGlowingFab(
              key: const ValueKey('homeNewProjectFab'),
              icon: Icons.add,
              // Label bawaan sudah berawalan "+"; ikon plus menggantikannya.
              label: tr(context, 'newProject').replaceFirst('+ ', ''),
              onPressed: () => context.push('/new'),
            ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.pad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    tr(context, 'homeTitle'),
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.settings_outlined),
                    color: Theme.of(context).colorScheme.onSurface,
                    onPressed: () => context.push('/settings'),
                  ),
                ],
              ),
              Expanded(
                child: projects.isEmpty || catalogue == null
                    ? EmptyState(
                        illustration: const EmptyIllustration(),
                        title: tr(context, 'homeEmpty'),
                        subtitle: tr(context, 'homeEmptySub'),
                        actionLabel: tr(context, 'newProject'),
                        onAction: () => context.push('/new'),
                      )
                    : ProjectGrid(
                        projects: projects,
                        catalogue: catalogue,
                        env: env,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
