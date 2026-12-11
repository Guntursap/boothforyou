import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';

/// Judul + subjudul halaman welcome dengan animasi ganti halaman:
/// blur-in + fade + geser sedikit.
///
/// Controller dipegang sendiri (bukan `AnimatedSwitcher`: controller
/// internalnya berhenti di ~11% di build web, teks jadi pudar permanen).
/// Nilai awal 1, jadi frame pertama langsung tajam dan penuh.
class WelcomePageText extends StatefulWidget {
  const WelcomePageText({
    super.key,
    required this.index,
    required this.titleKey,
    required this.subKey,
  });

  final int index;
  final String titleKey;
  final String subKey;

  @override
  State<WelcomePageText> createState() => _WelcomePageTextState();
}

class _WelcomePageTextState extends State<WelcomePageText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    value: 1,
  );

  @override
  void didUpdateWidget(covariant WelcomePageText old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = Curves.easeOut.transform(_c.value);
        final sigma = (1 - t) * 10;
        Widget out = FractionalTranslation(
          translation: Offset(0.15 * (1 - t), 0),
          child: Opacity(opacity: t, child: child),
        );
        if (sigma > 0.05) {
          out = ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            child: out,
          );
        }
        return out;
      },
      child: Column(
        key: ValueKey(widget.index),
        children: [
          Text(
            tr(context, widget.titleKey),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            tr(context, widget.subKey),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
