// The fake picker needs the platform interface packages; both arrive through
// image_picker and stay transitive (no dev dependency added).
// ignore_for_file: depend_on_referenced_packages

import 'package:flutter_test/flutter_test.dart';
import 'package:boothforyou/core/image/photo_import.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// Picks three files regardless of the limit; proves nothing is cropped.
class _FakePicker extends ImagePickerPlatform with MockPlatformInterfaceMixin {
  @override
  Future<List<XFile>> getMultiImageWithOptions({
    MultiImagePickerOptions options = const MultiImagePickerOptions(),
  }) async =>
      [XFile('a.jpg'), XFile('b.jpg'), XFile('c.jpg')];
}

void main() {
  test('gallery returns the picked files untouched, capped at max', () async {
    final prev = ImagePickerPlatform.instance;
    ImagePickerPlatform.instance = _FakePicker();
    addTearDown(() => ImagePickerPlatform.instance = prev);
    final files = await importFromGallery(2);
    expect(files.map((f) => f.path), ['a.jpg', 'b.jpg']);
  });

  test('max <= 0 picks nothing', () async {
    expect(await importFromGallery(0), isEmpty);
  });
}
