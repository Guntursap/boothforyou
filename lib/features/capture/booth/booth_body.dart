import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/strings.dart';
import 'booth_preview.dart';
import 'booth_rail.dart';
import 'booth_shutter.dart';

/// Timer choices offered by the rail, in seconds (0 = no countdown).
const boothTimerChoices = [0, 3, 5, 10];

/// Isi layar booth: preview, rail, countdown/progress, timer picker,
/// shutter, close. Tanpa state: semua nilai datang dari `_BoothScreenState`.
class BoothBody extends StatelessWidget {
  final CameraController? controller;
  final int frames;
  final bool running;
  final int? count;
  final int taken;

  /// Front-camera flash: the whole screen goes white for the shot.
  final bool white;
  final String timerLabel;
  final bool timerMenu;
  final FlashMode flash;
  final VoidCallback onClose;
  final VoidCallback? onShutter;
  final VoidCallback? onFlash;
  final VoidCallback? onFlip;
  final VoidCallback? onTimer;
  final void Function(int seconds) onTimerPick;

  const BoothBody({
    super.key,
    required this.controller,
    required this.frames,
    required this.running,
    required this.count,
    required this.taken,
    this.white = false,
    required this.timerLabel,
    required this.timerMenu,
    required this.flash,
    required this.onClose,
    required this.onShutter,
    required this.onFlash,
    required this.onFlip,
    required this.onTimer,
    required this.onTimerPick,
  });

  @override
  Widget build(BuildContext context) {
    final controller = this.controller;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          if (controller != null && controller.value.isInitialized)
            Positioned.fill(child: BoothPreview(controller: controller))
          else
            const Center(child: CircularProgressIndicator()),
          if (white) const Positioned.fill(child: ColoredBox(color: Colors.white)),
          SafeArea(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  // Dark during the white flash, or it vanishes into it.
                  icon: Icon(Icons.close,
                      color: white ? Colors.black54 : Colors.white, size: 30),
                  onPressed: onClose,
                ),
                const Spacer(),
                BoothRail(
                  framesLeft: frames - taken,
                  flash: flash,
                  timerLabel: timerLabel,
                  onFlash: onFlash,
                  onFlip: onFlip,
                  onTimer: onTimer,
                ),
              ],
            ),
          ),
          if (running && taken < frames)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (count != null)
                    Text(
                      '$count',
                      style: const TextStyle(
                        fontSize: 120,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        shadows: [
                          Shadow(blurRadius: 24, color: Colors.black54),
                        ],
                      ),
                    ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      tr(context, 'photoOfTotal')
                          .replaceAll('{i}', '${taken + 1}')
                          .replaceAll('{n}', '$frames'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (timerMenu)
            Positioned(
              bottom: 40 + MediaQuery.of(context).padding.bottom + 116,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final s in boothTimerChoices)
                        _timerChoice(context, s),
                    ],
                  ),
                ),
              ),
            ),
          Positioned(
            bottom: 40 + MediaQuery.of(context).padding.bottom,
            left: 0,
            right: 0,
            child: Center(child: BoothShutter(onTap: onShutter)),
          ),
        ],
      ),
    );
  }

  Widget _timerChoice(BuildContext context, int seconds) {
    final label = seconds == 0
        ? tr(context, 'timerOff')
        : '$seconds ${tr(context, 'secSuffix')}';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: TextButton(
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 40),
        ),
        onPressed: () => onTimerPick(seconds),
        child: Text(label),
      ),
    );
  }
}
