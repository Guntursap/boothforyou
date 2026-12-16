import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

/// Kartu datar `surfaceContainer` untuk info versi dan catatan rilis.
Widget updateCard(ColorScheme scheme, List<Widget> children) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );

/// Label seksi huruf besar selaras `SettingsGroup`.
Widget updateSectionLabel(ColorScheme scheme, String label) => Padding(
      padding: const EdgeInsets.only(left: 12, bottom: 8),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontSize: AppTokens.fontMeta,
          fontWeight: FontWeight.bold,
          color: scheme.onSurfaceVariant,
          letterSpacing: 1.2,
        ),
      ),
    );

/// Tombol utama di dock update (tinggi 50, radius 14, aman di dalam Row).
ButtonStyle _dockButtonStyle({Color? bg, Color? fg, BorderSide? side}) =>
    FilledButton.styleFrom(
      backgroundColor: bg,
      foregroundColor: fg,
      side: side,
      minimumSize: const Size(0, 50),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: const TextStyle(
          fontSize: AppTokens.fontBody, fontWeight: FontWeight.w600),
    );

Widget updatePrimaryButton(String label, VoidCallback onTap) => FilledButton(
      style: _dockButtonStyle(),
      onPressed: onTap,
      child: Text(label),
    );

/// Tombol sekunder tonal (`surfaceContainer` + garis `outline`).
Widget updateTonalButton(ColorScheme s, String label, VoidCallback onTap) =>
    FilledButton.tonal(
      style: _dockButtonStyle(
          bg: s.surfaceContainer, fg: s.onSurface, side: BorderSide(color: s.outline)),
      onPressed: onTap,
      child: Text(label),
    );

/// Maks dua tombol berdampingan dengan lebar sama.
Widget updateButtonRow(Widget a, Widget b) => Row(children: [
      Expanded(child: a), const SizedBox(width: 10), Expanded(child: b),
    ]);

/// Judul status rata kiri di dock bawah.
Widget updateDockHeading(String text, {Color? color, bool tabular = false}) =>
    Text(
      text,
      style: TextStyle(
        fontSize: AppTokens.fontSection,
        fontWeight: FontWeight.w700,
        color: color,
        fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
      ),
    );

/// Transisi ukuran + fade/geser halus saat fase dock berubah.
Widget updateDockTransition(Object phaseKey, Widget child) => AnimatedSize(
      duration: AppTokens.motionBase,
      curve: Curves.easeOutCubic,
      alignment: Alignment.bottomCenter,
      child: AnimatedSwitcher(
        duration: AppTokens.motionBase,
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (c, a) => FadeTransition(
          opacity: a,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.06),
              end: Offset.zero,
            ).animate(a),
            child: c,
          ),
        ),
        child: KeyedSubtree(key: ValueKey(phaseKey), child: child),
      ),
    );
