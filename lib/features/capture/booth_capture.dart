import 'dart:io';

import '../../core/image/photo_capture.dart';

/// In-app booth capture. The screen opener is injected (editor passes a
/// `Navigator.push` closure), so this class owns no BuildContext and any
/// feature can reuse it.
class BoothPhotoCapture implements PhotoCapture {
  BoothPhotoCapture({required this.openBooth});

  final Future<List<File>?> Function(int frames) openBooth;

  @override
  Future<List<File>> capture({required int slots, double? aspect}) async =>
      await openBooth(slots) ?? [];
}
