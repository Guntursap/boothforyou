import 'package:material_ui/material_ui.dart';

import '../../../../l10n/strings.dart';

/// Compact PRO marker for panel minis.
class ProBadge extends StatelessWidget {
  const ProBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFA8A25E),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Text(
        'PRO',
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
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
