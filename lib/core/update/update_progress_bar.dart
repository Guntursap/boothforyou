import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import 'update_dock_parts.dart';
import 'update_progress_painter.dart';

/// Persentase yang berputar halus (`motionBase`) dengan angka tabular.
Widget updatePercentHeading(String template, int percent) =>
    TweenAnimationBuilder<double>(
      tween: Tween<double>(end: percent.toDouble()),
      duration: AppTokens.motionBase,
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => updateDockHeading(
        template.replaceAll('{percent}', '${v.round()}'),
        tabular: true,
      ),
    );

/// Bar progress halus 6dp: interpolasi lebar antar chunk (`motionBase`),
/// kilau melintas saat unduhan aktif, dan mode indeterminate saat `value == null`.
class UpdateProgressBar extends StatefulWidget {
  const UpdateProgressBar({super.key, this.value});

  /// `0.0..1.0` untuk progres pasti; `null` untuk indeterminate.
  final double? value;

  @override
  State<UpdateProgressBar> createState() => _UpdateProgressBarState();
}

class _UpdateProgressBarState extends State<UpdateProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  bool get _shouldAnimate => widget.value == null || widget.value! < 1.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  @override
  void didUpdateWidget(UpdateProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPulse();
  }

  void _syncPulse() {
    final disabled = MediaQuery.disableAnimationsOf(context);
    if (!disabled && _shouldAnimate) {
      if (!_pulse.isAnimating) _pulse.repeat();
    } else {
      _pulse.stop();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final disabled = MediaQuery.disableAnimationsOf(context);
    final target = (widget.value ?? 0.0).clamp(0.0, 1.0);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: target),
      duration: disabled ? Duration.zero : AppTokens.motionBase,
      curve: Curves.easeOutCubic,
      builder: (_, fill, _) => AnimatedBuilder(
        animation: _pulse,
        builder: (_, _) => SizedBox(
          height: 6,
          width: double.infinity,
          child: CustomPaint(
            painter: UpdateProgressPainter(
              fill: fill,
              pulse: _pulse.value,
              indeterminate: widget.value == null,
              showSheen: !disabled && widget.value != null && fill < 1.0,
              trackColor: s.outline,
              fillColor: s.primary,
              sheenColor: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
