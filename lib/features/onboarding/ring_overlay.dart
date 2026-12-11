import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';

/// Angka besar di tengah helix (padanan tahun 2019→2025 di rujukan):
/// jumlah template yang MENGHITUNG NAIK selama helix, dengan unit kecil di
/// bawahnya (padanan "18 places"). Kartu lewat di depan dan belakangnya.
class RingHelixCount extends StatelessWidget {
  final double progress;
  final int count;

  const RingHelixCount({
    super.key,
    required this.progress,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    // Rujukan mengganti angka tahun secara BERTAHAP, bukan meluncur terus.
    // Jadi hitungan di sini juga melompat per langkah (6 langkah sepanjang
    // helix), tiap langkah ditahan ±0,06 progress supaya terbaca.
    final t = (progress / 0.46).clamp(0.0, 1.0);
    const steps = 6;
    final step = ((t * steps).floor() / steps).clamp(0.0, 1.0);
    final start = count > 20 ? 12 : 1;
    final value = (start + (count - start) * _easeOut(step)).round();
    final fade = (1 - (progress - 0.62) / 0.08).clamp(0.0, 1.0);
    if (fade <= 0) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return IgnorePointer(
      child: Opacity(
        opacity: fade,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$value',
              textAlign: TextAlign.center,
              // Lebar angka tetap: hitungan tidak "bergoyang" saat digit
              // bertambah (2019 → 2025 di rujukan juga stabil).
              style: TextStyle(
                fontSize: 112,
                height: 0.95,
                fontWeight: FontWeight.w800,
                letterSpacing: -5,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              tr(context, 'welcomeCountUnit'),
              style: TextStyle(
                fontSize: 15,
                letterSpacing: 0.2,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ease-out sederhana untuk hitungan bertahap (tanpa dependensi kurva).
double _easeOut(double t) => 1 - (1 - t) * (1 - t);
