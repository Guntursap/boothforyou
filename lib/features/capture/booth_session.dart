import 'dart:io';

import 'package:camera/camera.dart';

/// Countdown + burst capture, mirroring `booth_session.dart`. The screen
/// drives the UI (numbers, progress); this only sequences the shots.
Future<List<File>?> runBoothCapture({
  required CameraController controller,
  required int frames,
  required Future<void> Function(int secondsLeft) onTick,
  required void Function(int taken, int total) onShot,
  Duration gap = const Duration(milliseconds: 450),
}) async {
  for (var s = 3; s >= 1; s--) {
    await onTick(s);
  }
  final out = <File>[];
  for (var i = 0; i < frames; i++) {
    try {
      final shot = await controller.takePicture();
      out.add(File(shot.path));
      onShot(out.length, frames);
      if (i < frames - 1) await Future.delayed(gap);
    } catch (_) {
      return null;
    }
  }
  return out;
}
