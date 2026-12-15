import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/catalogue/models.dart';
import '../../../l10n/strings.dart';
import 'editorial_enter.dart';
import 'editorial_headline.dart';
import 'editorial_tokens.dart';
import 'onboarding_strip.dart';

/// Layar 2: judul kanan atas 4 baris (2 terakhir oranye brand), subteks kanan,
/// tiga strip dikipas di kiri-bawah (belakang kiri, belakang kanan, depan
/// tengah paling besar).
class PageSkin extends StatelessWidget {
  final LayoutTemplate template;

  /// Tiga skin berurutan: belakang kiri, belakang kanan, depan tengah.
  final List<SkinDef> skins;
  final List<FilterDef> filters;
  final bool active;

  const PageSkin({
    super.key,
    required this.template,
    required this.skins,
    required this.filters,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final h = c.maxHeight;
        final w = c.maxWidth;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: EditorialTokens.pad,
              right: EditorialTokens.pad,
              top: h * 0.09,
              child: EditorialEnter(
                active: active,
                offset: const Offset(0, 0.06),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    EditorialHeadline(
                      lines: [
                        tr(context, 'ob2l1'),
                        tr(context, 'ob2l2'),
                        tr(context, 'ob2l3'),
                        tr(context, 'ob2l4'),
                      ],
                      align: TextAlign.right,
                      accentFrom: 2,
                      accent: Theme.of(context).colorScheme.primary,
                      fontSize: w * 0.125,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      tr(context, 'ob2sub'),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.3,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: h * 0.40,
              height: h * 0.42,
              child: EditorialEnter(
                active: active,
                offset: const Offset(0, 0.10),
                delay: const Duration(milliseconds: 90),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: w * 0.06,
                      top: h * 0.42 * 0.16,
                      child: OnboardingStrip(
                        template: template,
                        skin: skins[0],
                        filters: filters,
                        height: h * 0.30,
                        angle: 14 * math.pi / 180,
                        photoOffset: 1,
                      ),
                    ),
                    Positioned(
                      left: w * 0.32,
                      top: h * 0.42 * 0.02,
                      child: OnboardingStrip(
                        template: template,
                        skin: skins[1],
                        filters: filters,
                        height: h * 0.32,
                        angle: -12 * math.pi / 180,
                        photoOffset: 3,
                      ),
                    ),
                    Positioned(
                      left: w * 0.19,
                      top: h * 0.42 * 0.10,
                      child: OnboardingStrip(
                        template: template,
                        skin: skins[2],
                        filters: filters,
                        height: h * 0.38,
                        angle: 2 * math.pi / 180,
                        photoOffset: 4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
