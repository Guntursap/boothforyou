import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:boothforyou/core/image/photo_cache.dart';
import 'package:boothforyou/core/image/photo_source.dart';
import 'package:boothforyou/core/render/photo_adjust.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// 100x100: left half red, right half blue, so the crop window shows up
/// in the sampled pixel.
Future<Uint8List> _redBluePng() async {
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec);
  c.drawRect(const Rect.fromLTWH(0, 0, 50, 100), Paint()..color = Colors.red);
  c.drawRect(
      const Rect.fromLTWH(50, 0, 50, 100), Paint()..color = Colors.blue);
  final img = await rec.endRecording().toImage(100, 100);
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  return bytes!.buffer.asUint8List();
}

Future<Color> _pixel(ui.Image img, double fx) async {
  final bytes = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
  final x = (img.width * fx).floor().clamp(0, img.width - 1);
  final y = img.height ~/ 2;
  final i = (y * img.width + x) * 4;
  return Color.fromARGB(bytes!.getUint8(i + 3), bytes.getUint8(i),
      bytes.getUint8(i + 1), bytes.getUint8(i + 2));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late PhotoSource src;
  // 0.5 aspect slot: cover window is 50x100 inside the 100x100 image, so
  // 50px of horizontal travel is the whole pan range.
  const aspect = 0.5;

  setUpAll(() async {
    src = PhotoSource.memory(await _redBluePng(), 'redblue');
  });

  test('cover crop centers by default', () async {
    final cache = PhotoImageCache();
    final img =
        await cache.coverCrop(src, aspect, const SlotCrop(), maxEdge: 100);
    expect((await _pixel(img, 0.05)).toARGB32(), Colors.red.toARGB32());
    expect((await _pixel(img, 0.95)).toARGB32(), Colors.blue.toARGB32());
  });

  test('dragging left reveals the right edge of the wide photo', () async {
    final cache = PhotoImageCache();
    final img = await cache.coverCrop(src, aspect, const SlotCrop(dx: -1),
        maxEdge: 100);
    expect((await _pixel(img, 0.5)).toARGB32(), Colors.blue.toARGB32());
  });

  test('dragging right reveals the left edge', () async {
    final cache = PhotoImageCache();
    final img = await cache.coverCrop(src, aspect, const SlotCrop(dx: 1),
        maxEdge: 100);
    expect((await _pixel(img, 0.5)).toARGB32(), Colors.red.toARGB32());
  });

  test('a half-slot drag moves the window by half its width', () async {
    final cache = PhotoImageCache();
    // Window is 50 wide, travel 50. Dragging half a slot right moves it
    // 25px left of centre → window 0..50, the whole red half.
    final img = await cache.coverCrop(src, aspect, const SlotCrop(dx: 0.5),
        maxEdge: 100);
    expect((await _pixel(img, 0.05)).toARGB32(), Colors.red.toARGB32());
    expect((await _pixel(img, 0.95)).toARGB32(), Colors.red.toARGB32());
  });

  test('zoom keeps the window inside the photo', () async {
    final cache = PhotoImageCache();
    final img = await cache.coverCrop(
        src, aspect, const SlotCrop(scale: 2, dx: -5),
        maxEdge: 100);
    expect((await _pixel(img, 0.5)).toARGB32(), Colors.blue.toARGB32());
  });
}
