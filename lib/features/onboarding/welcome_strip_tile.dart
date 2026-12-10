import 'package:flutter/material.dart';

import '../../core/catalogue/models.dart';
import '../../widgets/strip_thumb.dart';

/// Satu kartu pita welcome: template asli (dressed, dipotong kotak) atau
/// placeholder kamera saat katalog belum termuat.
class WelcomeStripTile extends StatelessWidget {
  const WelcomeStripTile({
    super.key,
    required this.template,
    this.width = 96,
    this.height = 104,
  });

  final LayoutTemplate? template;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final template = this.template;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: width,
        height: height,
        child: template == null
            ? Container(
                color: scheme.surfaceContainer,
                child: Icon(
                  Icons.photo_camera_outlined,
                  size: 36,
                  color: scheme.onSurfaceVariant,
                ),
              )
            : FittedBox(
                fit: BoxFit.cover,
                child: StripThumb(
                  template: template,
                  width: width,
                  mode: StripThumbMode.dressed,
                ),
              ),
      ),
    );
  }
}
