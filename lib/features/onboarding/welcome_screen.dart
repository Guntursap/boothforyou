import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/catalogue/catalogue_repository.dart';
import '../../core/catalogue/models.dart';
import '../../data/providers/app_providers.dart';
import 'editorial/editorial_tokens.dart';
import 'editorial/onboarding_bottom_bar.dart';
import 'editorial/page_finish.dart';
import 'editorial/page_intro.dart';
import 'editorial/page_skin.dart';

/// Onboarding editorial 3 layar: latar hitam, headline raksasa, strip
/// katalog asli sebagai hero. Swipe atau tombol Lanjut/Mulai.
///
/// Komposisi tiap layar beda (intro kiri, skin kanan, penutup tengah) tapi
/// identitasnya satu. Seluruh konten dibatasi kolom 560 px terpusat.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  static const _count = 3;

  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (_index < _count - 1) {
      await _controller.animateToPage(
        _index + 1,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    await ref.read(prefsServiceProvider).setOnboardingDone();
    ref.read(onboardingDoneProvider.notifier).value = true;
    if (mounted) context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final catalogue = ref.watch(catalogueProvider).asData?.value;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) {
            final colW = math.min(c.maxWidth, EditorialTokens.colMax);
            return Center(
              child: SizedBox(
                width: colW,
                height: c.maxHeight,
                child: Stack(
                  children: [
                    Positioned.fill(child: _pager(catalogue)),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: OnboardingBottomBar(
                        index: _index,
                        count: _count,
                        onNext: _next,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _pager(Catalogue? cat) {
    final portrait = cat?.templateById('strip_portrait_3');
    final classic = cat?.templateById('strip_classic_3');
    final disco = cat?.skinById('disco_night');
    final boo = cat?.skinById('boo');
    final blossom = cat?.skinById('cherry_blossom');
    final picnic = cat?.skinById('cherry_picnic');
    final beach = cat?.skinById('beach_day');
    final filters = cat == null ? const <FilterDef>[] : _slotFilters(cat);
    if (portrait == null ||
        classic == null ||
        disco == null ||
        boo == null ||
        blossom == null ||
        picnic == null ||
        beach == null) {
      // Katalog belum siap: layar kosong, bukan komposisi setengah jadi.
      return ColoredBox(color: Theme.of(context).colorScheme.surface);
    }
    return PageView(
      controller: _controller,
      onPageChanged: (i) => setState(() => _index = i),
      children: [
        PageIntro(
          template: portrait,
          skin: disco,
          filters: filters,
          active: _index == 0,
        ),
        PageSkin(
          template: classic,
          skins: [boo, blossom, picnic],
          filters: filters,
          active: _index == 1,
        ),
        PageFinish(
          template: portrait,
          skin: beach,
          filters: filters,
          active: _index == 2,
        ),
      ],
    );
  }

  /// Satu filter netral per slot (foto contoh tidak perlu grading).
  static List<FilterDef> _slotFilters(Catalogue cat) {
    final none = cat.filters.firstWhere(
      (f) => f.id == 'none',
      orElse: () => cat.filters.first,
    );
    return [none, none, none];
  }
}
