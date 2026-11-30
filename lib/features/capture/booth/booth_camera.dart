import 'package:camera/camera.dart';

/// Hasil percobaan membuka kamera: daftar lensa, controller aktif (null
/// bila gagal), dan flag izin ditolak.
class BoothCameraStart {
  final List<CameraDescription> lenses;
  final CameraController? controller;
  final bool denied;

  const BoothCameraStart({
    required this.lenses,
    required this.controller,
    required this.denied,
  });
}

/// Ambil daftar lensa lalu inisialisasi kamera pada `lens` (indeks di luar
/// jangkauan jatuh ke 0). Flash diterapkan setelah init.
Future<BoothCameraStart> startBoothCamera({
  required int lens,
  required FlashMode flash,
}) async {
  var lenses = const <CameraDescription>[];
  try {
    lenses = await availableCameras();
    if (lenses.isEmpty) {
      return BoothCameraStart(lenses: lenses, controller: null, denied: true);
    }
    final controller = CameraController(
      lenses[lens >= lenses.length ? 0 : lens],
      ResolutionPreset.high,
      enableAudio: false,
    );
    await controller.initialize();
    await controller.setFlashMode(flash);
    return BoothCameraStart(
      lenses: lenses,
      controller: controller,
      denied: false,
    );
  } on CameraException {
    return BoothCameraStart(lenses: lenses, controller: null, denied: true);
  } catch (_) {
    return BoothCameraStart(lenses: lenses, controller: null, denied: true);
  }
}

/// Flash berikutnya dalam siklus off -> auto -> always.
FlashMode nextFlashMode(FlashMode current) {
  const order = [FlashMode.off, FlashMode.auto, FlashMode.always];
  return order[(order.indexOf(current) + 1) % order.length];
}
