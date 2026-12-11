import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';

/// Counter jumlah template di bawah ring, muncul saat kartu mendarat.
class RingCounter extends StatelessWidget {
  final double progress;
  final int count;

  const RingCounter({super.key, required this.progress, required this.count});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: ((progress - 0.62) / 0.10).clamp(0.0, 1.0),
      child: Text(
        trCount(context, 'welcomeTemplateCount', count),
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 13,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Hint di bawah ring: "Geser untuk memutar".
class RingHint extends StatelessWidget {
  final double progress;

  const RingHint({super.key, required this.progress});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: ((progress - 0.66) / 0.10).clamp(0.0, 1.0),
      child: Text(
        tr(context, 'welcomeDragHint'),
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 11,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Teks tengah terowongan: `104 template` + subteks (pengganti "8 years.").
class RingTunnelLabel extends StatelessWidget {
  final double progress;
  final int count;

  const RingTunnelLabel({
    super.key,
    required this.progress,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    final t = ((progress - 0.56) / 0.06).clamp(0.0, 1.0) *
        (1 - ((progress - 0.72) / 0.06).clamp(0.0, 1.0));
    if (t <= 0) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return IgnorePointer(
      child: Opacity(
        opacity: t,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              trCount(context, 'welcomeTemplateCount', count),
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              tr(context, 'welcomeTunnelSub'),
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
