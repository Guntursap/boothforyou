import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as imglib;

/// WebP adalah format ekspor baru; encoder harus menghasilkan container
/// RIFF/WEBP yang bisa dibaca ulang dengan dimensi sama.
void main() {
  test('encodeWebP menghasilkan RIFF/WEBP yang bisa didekode', () {
    final raw = File('test/fixtures/sample_photo.png').readAsBytesSync();
    final src = imglib.decodeImage(raw);
    expect(src, isNotNull);

    final out = Uint8List.fromList(
      imglib.encodeWebP(src!, lossless: false, quality: 90),
    );

    expect(String.fromCharCodes(out.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(out.sublist(8, 12)), 'WEBP');

    final back = imglib.decodeImage(out);
    expect(back, isNotNull);
    expect(back!.width, src.width);
    expect(back.height, src.height);
  });
}
