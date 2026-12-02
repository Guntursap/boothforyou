import 'dart:io';

import 'package:camera/camera.dart';

/// Countdown + burst, like the original booth: each slot gets its own
/// [timer]-second countdown ("2", "1", ...), then the shot. The screen
/// drives the UI through [onCount] / [onShot]; null count = counting done.
/// [timer] 0 skips the countdown.
///
/// Front cameras have no hardware flash, so [whiteFlash] paints the screen
/// white through [onFlash] at the instant of each shot (original parity).
Future<List<File>?> runBoothCapture({
  required CameraController controller,
  required int frames,
  required int timer,
  required void Function(int? count) onCount,
  required void Function(int taken) onShot,
  bool whiteFlash = false,
  void Function(bool on)? onFlash,
  Duration gap = const Duration(milliseconds: 450),
}) async {
  final out = <File>[];
  for (var i = 0; i < frames; i++) {
    for (var s = timer; s >= 1; s--) {
      onCount(s);
      await Future.delayed(const Duration(seconds: 1));
    }
    onCount(null);
    try {
      if (whiteFlash) {
        // Let the white frame reach the screen before the shutter.
        onFlash?.call(true);
        await Future.delayed(const Duration(milliseconds: 250));
      }
      final pending = controller.takePicture();
      if (whiteFlash) {
        // Short flash: release it once the shutter fired.
        await Future.delayed(const Duration(milliseconds: 120));
        onFlash?.call(false);
      }
      final shot = await pending;
      out.add(File(shot.path));
      onShot(out.length);
    } catch (_) {
      for (final f in out) {
        try {
          await f.delete();
        } catch (_) {}
      }
      return null;
    } finally {
      if (whiteFlash) onFlash?.call(false);
    }
    if (i < frames - 1) await Future.delayed(gap);
  }
  return out;
}
