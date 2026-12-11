import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';

/// Counter jumlah template di bawah ring. [progress] adalah nilai intro
/// 0..1: teks baru terbaca setelah kartu mendarat (±0.62).
class RingCounter extends StatelessWidget {
  final double progress;
  final int count;

  const RingCounter({super.key, required this.progress, required this.count});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: ((progress - 0.55) / 0.07).clamp(0.0, 1.0),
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
