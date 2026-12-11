import 'package:material_ui/material_ui.dart';

import '../../../core/catalogue/models.dart';
import '../../../core/image/photo_source.dart';
import '../../../widgets/template_canvas.dart';
import 'onboarding_photos.dart';

/// Satu strip katalog (dressed, berisi foto contoh) untuk hero onboarding.
///
/// Tinggi jadi acuan; lebar diturunkan dari aspek kanvas template.
/// [angle] radian, [photoOffset] menggeser foto contoh antar strip.
/// Non-interaktif (IgnorePointer) supaya swipe PageView tetap jalan.
class OnboardingStrip extends StatelessWidget {
  final LayoutTemplate template;
  final SkinDef skin;
  final List<FilterDef> filters;
  final double height;
  final double angle;
  final int photoOffset;

  const OnboardingStrip({
    super.key,
    required this.template,
    required this.skin,
    required this.filters,
    required this.height,
    this.angle = 0,
    this.photoOffset = 0,
  });

  @override
  Widget build(BuildContext context) {
    final width = height * template.canvasW / template.canvasH;
    final photos = <PhotoSource?>[
      for (var i = 0; i < template.slots.length; i++)
        onboardingPhoto(photoOffset + i),
    ];
    final caption = template.caption?.resolve(
          DateTime.now(),
          locale: Localizations.localeOf(context).languageCode,
        ) ??
        '';
    return IgnorePointer(
      child: Transform.rotate(
        angle: angle,
        child: SizedBox(
          width: width,
          child: TemplateCanvas(
            key: ValueKey('onb-${skin.id}-${photoOffset.toString()}'),
            layout: template,
            skin: skin,
            filters: filters,
            photos: photos,
            captionText: caption,
            displayWidth: width,
            hideChrome: true,
            photoMaxEdge: 512,
          ),
        ),
      ),
    );
  }
}
