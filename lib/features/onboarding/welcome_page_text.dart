import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../l10n/strings.dart';

/// Judul + subjudul halaman welcome dengan animasi ganti halaman.
class WelcomePageText extends StatelessWidget {
  const WelcomePageText({
    super.key,
    required this.index,
    required this.titleKey,
    required this.subKey,
  });

  final int index;
  final String titleKey;
  final String subKey;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      transitionBuilder: (child, animation) {
        // Judul nge-blur masuk (blur-in) ala headline RoamReel.
        final blur = Tween<double>(begin: 10, end: 0).animate(animation);
        return AnimatedBuilder(
          animation: blur,
          builder: (context, inner) => ImageFiltered(
            imageFilter: ui.ImageFilter.blur(
              sigmaX: blur.value,
              sigmaY: blur.value,
            ),
            child: inner,
          ),
          child: FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.15, 0),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
        );
      },
      child: Column(
        key: ValueKey(index),
        children: [
          Text(
            tr(context, titleKey),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            tr(context, subKey),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
