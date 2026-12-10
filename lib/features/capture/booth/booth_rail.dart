import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

/// Rail kontrol kanan: sisa frame, label timer, flash, flip kamera.
class BoothRail extends StatelessWidget {
  final int framesLeft;
  final FlashMode flash;
  final String timerLabel;
  final VoidCallback? onFlash;
  final VoidCallback? onFlip;
  final VoidCallback? onTimer;

  const BoothRail({
    super.key,
    required this.framesLeft,
    required this.flash,
    required this.timerLabel,
    required this.onFlash,
    required this.onFlip,
    this.onTimer,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 56, right: 12),
      child: Column(
        children: [
          BoothRailButton(
            icon: Icons.image_outlined,
            label: '$framesLeft',
            onTap: null,
          ),
          const SizedBox(height: 12),
          BoothRailButton(
            icon: Icons.timer_outlined,
            label: timerLabel,
            onTap: onTimer,
          ),
          const SizedBox(height: 12),
          BoothRailButton(
            icon: switch (flash) {
              FlashMode.off => Icons.flash_off_outlined,
              FlashMode.auto => Icons.flash_auto_outlined,
              FlashMode.always => Icons.flash_on_outlined,
              _ => Icons.flash_off_outlined,
            },
            onTap: onFlash,
          ),
          const SizedBox(height: 12),
          BoothRailButton(
            icon: Icons.cameraswitch_outlined,
            onTap: onFlip,
          ),
        ],
      ),
    );
  }
}

/// Tombol rail: ikon + label opsional, meredup saat tidak bisa ditekan.
class BoothRailButton extends StatelessWidget {
  final IconData icon;
  final String? label;
  final VoidCallback? onTap;

  const BoothRailButton({
    super.key,
    required this.icon,
    this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onTap == null && label == null ? 0.5 : 1,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: 52,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 24),
              if (label != null)
                Text(
                  label!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
