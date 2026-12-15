import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/catalogue/models.dart';
import '../../../l10n/strings.dart';
import 'editorial_enter.dart';
import 'editorial_headline.dart';
import 'editorial_tokens.dart';
import 'onboarding_strip.dart';

/// Layar 3: judul tengah (baris terakhir oranye brand), subteks tengah, strip
/// Beach Day tegak di tengah bawah judul.
class PageFinish extends StatelessWidget {
  final LayoutTemplate template;
  final SkinDef skin;
  final List<FilterDef> filters;
  final bool active;

  const PageFinish({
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
          children: [
            Positioned(
              left: EditorialTokens.pad,
              right: EditorialTokens.pad,
              top: h * 0.10,
              child: EditorialEnter(
                active: active,
                offset: const Offset(0, 0.06),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    EditorialHeadline(
                      lines: [
                        tr(context, 'ob3l1'),
                        tr(context, 'ob3l2'),
                        tr(context, 'ob3l3'),
                      ],
                      align: TextAlign.center,
                      accentFrom: 2,
                      accent: Theme.of(context).colorScheme.primary,
                      fontSize: w * 0.135,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      tr(context, 'ob3sub'),
                      textAlign: TextAlign.center,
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
              top: h * 0.42,
              child: EditorialEnter(
                active: active,
                offset: const Offset(0, 0.10),
                delay: const Duration(milliseconds: 90),
                child: Center(
                  child: OnboardingStrip(
                    template: template,
                    skin: skin,
                    filters: filters,
                    height: h * 0.38,
                    angle: -3 * math.pi / 180,
                    photoOffset: 2,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
