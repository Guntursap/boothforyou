import 'package:flutter_test/flutter_test.dart';
import 'package:boothforyou/data/models/export_preset.dart';

void main() {
  test('resolve falls back to medsos', () {
    expect(ExportPreset.resolve('nope').id, 'medsos');
    expect(ExportPreset.resolve('full').id, 'full');
    expect(ExportPreset.resolve('strip').id, 'strip');
    expect(ExportPreset.resolve('photo').id, 'photo');
    expect(ExportPreset.resolve('story').id, 'story');
    expect(ExportPreset.resolve('light').id, 'light');
  });

  test('medsos caps at 1440, prints at 1800, full is native x2', () {
    expect(ExportPreset.medsos.edgeFor(4000), 1440);
    expect(ExportPreset.stripPrint.edgeFor(4000), 1800);
    expect(ExportPreset.photoPrint.edgeFor(100), 1800);
    expect(ExportPreset.full.edgeFor(1080), 2160);
  });

  test('story 1920 dan light 1080, default tetap medsos', () {
    expect(ExportPreset.story.edgeFor(4000), 1920);
    expect(ExportPreset.light.edgeFor(4000), 1080);
    expect(ExportPreset.resolve('light').edgeFor(4000), 1080);
  });
}
