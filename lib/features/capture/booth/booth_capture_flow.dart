import 'dart:io';

import 'package:camera/camera.dart';

import '../booth_session.dart';

/// Countdown + burst dengan jeda satu detik per angka. Progres dilaporkan
/// lewat callback; pemanggil yang memutuskan apa yang di-set.
Future<List<File>?> runBoothFlow({
  required CameraController controller,
  required int frames,
  required void Function(int? count) onCount,
  required void Function(int taken) onShot,
}) {
  return runBoothCapture(
    controller: controller,
    frames: frames,
    onTick: (s) async {
      onCount(s);
      await Future.delayed(const Duration(seconds: 1));
    },
    onShot: (taken, _) => onShot(taken),
  );
}
