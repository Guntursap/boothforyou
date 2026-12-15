import 'package:material_ui/material_ui.dart';

import '../../../../l10n/strings.dart';

/// Penanda skin kurasi Mode Spesial: hati saat terbuka, gembok saat terkunci.
class SpecialBadge extends StatelessWidget {
  final bool locked;
  const SpecialBadge({super.key, required this.locked});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: tr(context, 'specialSkin'),
      child: Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          color: locked
              ? scheme.surfaceContainerHighest
              : const Color(0xFFE64650),
          shape: BoxShape.circle,
        ),
        child: Icon(
          locked ? Icons.lock : Icons.favorite,
          size: 11,
          color: locked ? scheme.onSurface : Colors.white,
        ),
      ),
    );
  }
}

/// Penanda skin unduhan (dari API, bukan bundled).
class RemoteBadge extends StatelessWidget {
  const RemoteBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: tr(context, 'skinRemote'),
      child: Container(
        width: 18,
        height: 18,
        decoration: const BoxDecoration(
          color: Color(0xFF5A8CF0),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.cloud_download_outlined,
          size: 11,
          color: Colors.black,
        ),
      ),
    );
  }
}

/// Red "new" star on the tile corner; size/colour measured on the original
/// Bingkai panel (`ref_colour_panel/README.md`).
class NewStarBadge extends StatelessWidget {
  const NewStarBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      decoration: const BoxDecoration(
        color: Color(0xFFE64650),
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.star, size: 11, color: Colors.black),
    );
  }
}
