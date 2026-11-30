
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../../../l10n/strings.dart';
import 'booth_preview.dart';
import 'booth_rail.dart';
import 'booth_shutter.dart';

/// Isi layar booth: preview, rail, countdown/progress, shutter, close.
/// Tanpa state: semua nilai datang dari `_BoothScreenState`.
class BoothBody extends StatelessWidget {
  final CameraController? controller;
  final int frames;
  final bool running;
  final int? count;
  final int taken;
  final FlashMode flash;
  final VoidCallback onClose;
  final VoidCallback? onShutter;
  final VoidCallback? onFlash;
  final VoidCallback? onFlip;

  const BoothBody({
    super.key,
    required this.controller,
    required this.frames,
    required this.running,
    required this.count,
    required this.taken,
    required this.flash,
    required this.onClose,
    required this.onShutter,
    required this.onFlash,
    required this.onFlip,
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
          SafeArea(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 30),
                  onPressed: onClose,
                ),
                const Spacer(),
                BoothRail(
                  framesLeft: frames - taken,
                  flash: flash,
                  timerLabel: tr(context, 'timerSeconds'),
                  onFlash: onFlash,
                  onFlip: onFlip,
                ),
              ],
            ),
          ),
          if (count != null)
            Center(
              child: Text(
                '$count',
                style: const TextStyle(
                  fontSize: 120,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            )
          else if (running && taken > 0)
            Positioned(
              top: MediaQuery.of(context).padding.top + 12,
              left: 0,
              right: 0,
              child: Center(
                child: Text(
                  '$taken / $frames',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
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
}
