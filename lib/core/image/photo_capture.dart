import 'dart:io';

import 'photo_import.dart';

/// Photo source for the editor. Gallery is a pure core function;
/// booth navigation lives in `BoothPhotoCapture` (features/capture)
/// with the opener injected, so core never imports a feature.
abstract class PhotoCapture {
  Future<List<File>> capture({required int slots, double? aspect});
}

/// Gallery + UCrop crop via [importFromGallery].
class GalleryPhotoCapture implements PhotoCapture {
  const GalleryPhotoCapture();

  @override
  Future<List<File>> capture({required int slots, double? aspect}) =>
      importFromGallery(slots, aspect: aspect);
}
