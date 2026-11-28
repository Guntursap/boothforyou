import 'dart:io';

import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

/// Gallery side of the photo flow: pick up to [max], then crop each to
/// [aspect] (slot aspect) via UCrop. Cancelling a crop keeps the original.
///
/// Lives in core (not `features/capture`) because it is a pure function
/// with no UI of its own — any feature may import it.
Future<List<File>> importFromGallery(int max, {double? aspect}) async {
  if (max <= 0) return [];
  final files = await ImagePicker().pickMultiImage();
  final out = <File>[];
  for (final f in files.take(max)) {
    out.add(await cropToAspect(File(f.path), aspect));
  }
  return out;
}

/// Re-crop an existing file (Potong action). Cancelling keeps [file].
Future<File> cropToAspect(File file, double? aspect) =>
    _cropToAspect(file, aspect);

Future<File> _cropToAspect(File file, double? aspect) async {
  if (aspect == null || aspect <= 0) return file;
  try {
    final cropped = await ImageCropper().cropImage(
      sourcePath: file.path,
      aspectRatio: CropAspectRatio(ratioX: aspect, ratioY: 1),
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Crop',
          lockAspectRatio: true,
          hideBottomControls: true,
        ),
        IOSUiSettings(
          title: 'Crop',
          aspectRatioLockEnabled: true,
          resetAspectRatioEnabled: false,
        ),
      ],
    );
    if (cropped == null) return file;
    return File(cropped.path);
  } catch (_) {
    return file;
  }
}
