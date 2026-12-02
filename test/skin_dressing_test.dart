import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:boothforyou/core/catalogue/models.dart';
import 'package:boothforyou/widgets/template_canvas.dart';

/// Dressing fields that used to be ignored: `gradient`, `window.shadow` and
/// `window.rimColor`/`rimWidth`. Every assertion below reads real pixels of a
/// rendered canvas, so a painter refactor cannot quietly drop them again.
class Shot {
  final Uint8List rgba;
  final int w;
  Shot(this.rgba, this.w);

  int _i(int x, int y) => (y * w + x) * 4;

  String hex(int v) => v.toRadixString(16).padLeft(2, '0');

  String at(int x, int y) {
    final i = _i(x, y);
    return '#${hex(rgba[i])}${hex(rgba[i + 1])}${hex(rgba[i + 2])}';
  }

  int lum(int x, int y) {
    final i = _i(x, y);
    return (rgba[i] + rgba[i + 1] + rgba[i + 2]) ~/ 3;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Map<String, LayoutTemplate> layouts;
  late Map<String, SkinDef> skins;
  final key = GlobalKey();

  setUpAll(() {
    final tpl = jsonDecode(File('assets/templates/templates.json').readAsStringSync())
        as Map<String, dynamic>;
    final legacy = jsonDecode(File('assets/templates/skins.json').readAsStringSync())
        as Map<String, dynamic>;
    final themes =
        jsonDecode(File('assets/templates/skins/themes.json').readAsStringSync())
            as Map<String, dynamic>;
    layouts = {
      for (final e in (tpl['templates'] as List))
        (e as Map<String, dynamic>)['id'] as String: LayoutTemplate.fromJson(e)
    };
    skins = {
      for (final e in (legacy['skins'] as List))
        (e as Map<String, dynamic>)['id'] as String: SkinDef.fromJson(e),
      for (final e in (themes['skins'] as List))
        (e as Map<String, dynamic>)['id'] as String: SkinDef.fromJson(e),
    };
  });

  Future<Shot> render(WidgetTester tester, String layoutId, String skinId) async {
    final layout = layouts[layoutId]!;
    await tester.pumpWidget(MaterialApp(
      home: Center(
        child: RepaintBoundary(
          key: key,
          child: TemplateCanvas(
            layout: layout,
            skin: skins[skinId]!,
            photos: [for (var i = 0; i < layout.slots.length; i++) null],
            hideChrome: false,
            catalogBase: '',
            captionText: '2 DES 2026',
            filters: const [],
            displayWidth: 300,
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 30));
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
    await tester.pump();
    final shot = await tester.runAsync(() async {
      final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final img = await b.toImage(pixelRatio: 1);
      final d = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      return Shot(d!.buffer.asUint8List(), img.width);
    });
    return shot!;
  }

  testWidgets('gradient fills the canvas across the declared angle', (tester) async {
    for (final id in ['falling_leaves', 'snow_globe']) {
      final g = skins[id]!.raw['gradient'] as Map;
      expect(((g['angle'] as num).toDouble() % 180), 90,
          reason: '$id gradient is horizontal');
      final shot = await render(tester, 'strip_duo_2', id);
      expect(shot.at(3, shot.w ~/ 2), isNot(shot.at(shot.w - 4, shot.w ~/ 2)),
          reason: '$id gradient must vary left to right');
    }
  });

  testWidgets('window.shadow darkens below the window, plain does not',
      (tester) async {
    final layout = layouts['strip_duo_2']!;
    final shot = await render(tester, 'strip_duo_2', 'notebook');
    final k = shot.w / layout.canvasW;
    final s0 = layout.slots[0];
    final cx = ((s0.x + s0.w / 2) * k).round();
    final edge = ((s0.y + s0.h) * k).round();
    // A blurred shadow is a ramp, not one dark pixel: compare the darkest
    // band right under the window against the untouched background.
    final shadowed = [
      for (var dy = 0; dy <= 6; dy++) shot.lum(cx, edge + dy)
    ].reduce((a, b) => a < b ? a : b);
    final far = shot.lum(cx, edge + 24);
    expect(shadowed, lessThan(far),
        reason: 'notebook shadow makes the pixels right below the window darker');

    // Same sampling window on plain: it must not darken at all, so the
    // notebook fringe has to be clearly darker than plain's.
    final plain = await render(tester, 'strip_duo_2', 'plain');
    final plainNear = [
      for (var dy = 0; dy <= 6; dy++) plain.lum(cx, edge + dy)
    ].reduce((a, b) => a < b ? a : b);
    expect(shadowed + 8, lessThanOrEqualTo(plainNear),
        reason: 'notebook shadow makes the window edge darker than plain');
  });

  testWidgets('window.rimColor paints the outer band, frame colour the inner',
      (tester) async {
    final layout = layouts['strip_duo_2']!;
    final shot = await render(tester, 'strip_duo_2', 'ghost_squad');
    final w = skins['ghost_squad']!.raw['window'] as Map;
    final rim = (w['rimColor'] as String).toUpperCase();
    final frame = (w['colors'] as List).first as String;
    final k = shot.w / layout.canvasW;
    final s0 = layout.slots[0];
    final y = ((s0.y + s0.h / 2) * k).round();
    final from = ((s0.x - 4) * k).round();
    final seen = <String>[];
    for (var x = from; x < from + 40 && x < shot.w; x++) {
      final c = shot.at(x < 0 ? 0 : x, y);
      if (seen.isEmpty || seen.last != c) seen.add(c);
    }
    expect(seen.map((c) => c.toUpperCase()), contains(rim.toUpperCase()),
        reason: 'outer rim uses rimColor');
    expect(seen.map((c) => c.toUpperCase()), contains(frame.toUpperCase()),
        reason: 'frame colour still paints inside the rim');
  });
}
