import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/catalogue/models.dart';
import '../../data/providers/app_providers.dart';
import 'welcome_strip_tile.dart';

/// Pita kartu template asli yang mengalir pelan (idle drift) dan bisa
/// di-drag — pola cincin foto RoamReel, versi pita horizontal.
/// Drift berhenti saat pengguna men-drag, lanjut 2 detik setelah lepas.
class WelcomeStripCarousel extends ConsumerStatefulWidget {
  const WelcomeStripCarousel({super.key});

  @override
  ConsumerState<WelcomeStripCarousel> createState() =>
      _WelcomeStripCarouselState();
}

class _WelcomeStripCarouselState extends ConsumerState<WelcomeStripCarousel> {
  final _scroll = ScrollController();
  Timer? _drift;
  bool _paused = false;

  static const _cardW = 96.0;
  static const _cardH = 104.0;
  static const _gap = 10.0;

  @override
  void initState() {
    super.initState();
    _drift = Timer.periodic(const Duration(milliseconds: 50), (_) => _tick());
  }

  @override
  void dispose() {
    _drift?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _tick() {
    if (_paused || !_scroll.hasClients) return;
    final templates =
        ref.read(catalogueProvider).asData?.value.templates ?? const [];
    final count = templates.isEmpty ? 6 : templates.length.clamp(0, 10);
    final loop = count * (_cardW + _gap);
    final next = _scroll.offset + 1.2;
    _scroll.jumpTo(next >= loop ? next - loop : next);
  }

  Widget _tile(LayoutTemplate? template) =>
      WelcomeStripTile(template: template, width: _cardW, height: _cardH);

  @override
  Widget build(BuildContext context) {
    final templates =
        ref.watch(catalogueProvider).asData?.value.templates ?? const [];
    final tiles = templates.isEmpty
        ? List<Widget>.generate(6, (_) => _tile(null))
        : templates.take(10).map(_tile).toList();
    final items = [...tiles, ...tiles];
    return SizedBox(
      height: _cardH,
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n is ScrollUpdateNotification && n.dragDetails != null) {
            _paused = true;
          }
          if (n is ScrollEndNotification) {
            Future.delayed(const Duration(seconds: 2), () {
              if (mounted) _paused = false;
            });
          }
          return false;
        },
        child: ListView.separated(
          controller: _scroll,
          scrollDirection: Axis.horizontal,
          itemCount: items.length,
          separatorBuilder: (context, index) => const SizedBox(width: _gap),
          itemBuilder: (context, index) => items[index],
        ),
      ),
    );
  }
}
