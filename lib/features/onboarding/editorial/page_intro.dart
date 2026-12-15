import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/catalogue/models.dart';
import '../../../l10n/strings.dart';
import 'editorial_enter.dart';
import 'editorial_headline.dart';
import 'editorial_tokens.dart';
import 'onboarding_strip.dart';

/// Layar 1: judul kiri atas 4 baris (2 terakhir oranye) + strip Disco
/// Night besar di kanan, miring -5°, tepi kanan terpotong.
class PageIntro extends StatelessWidget {
  final LayoutTemplate template;
  final SkinDef skin;
  final List<FilterDef> filters;
  final bool active;

  const PageIntro({
    super.key,
    required this.template,
    required this.skin,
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
              right: -w * 0.12,
              top: h * 0.14,
              child: EditorialEnter(
                active: active,
                offset: const Offset(0.12, 0),
                child: OnboardingStrip(
                  template: template,
                  skin: skin,
                  filters: filters,
                  height: h * 0.72,
                  angle: -5 * math.pi / 180,
                ),
              ),
            ),
            Positioned(
              left: EditorialTokens.pad,
              right: EditorialTokens.pad,
              top: h * 0.10,
              child: EditorialEnter(
                active: active,
                offset: const Offset(0, 0.06),
                delay: const Duration(milliseconds: 90),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    EditorialHeadline(
                      lines: [
                        tr(context, 'ob1l1'),
                        tr(context, 'ob1l2'),
                        tr(context, 'ob1l3'),
                        tr(context, 'ob1l4'),
                      ],
                      accentFrom: 2,
                      accent: Theme.of(context).colorScheme.primary,
                      fontSize: w * 0.135,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      tr(context, 'ob1sub'),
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
          ],
        );
      },
    );
  }
}
