import 'dart:convert';
import 'dart:math' as math;
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:boothforyou/core/catalogue/models.dart';
import 'package:boothforyou/core/render/sticker/sticker_layout.dart';
import 'package:boothforyou/widgets/canvas/slot_style.dart';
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

  List<int> rgb(int x, int y) {
    final i = _i(x, y);
    return [rgba[i], rgba[i + 1], rgba[i + 2]];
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

  Future<Shot> render(WidgetTester tester, String layoutId, String skinId,
      {double displayWidth = 300, Color? backgroundOverride}) async {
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
            captionText: '2 DES 2026',
            filters: const [],
            displayWidth: displayWidth,
            backgroundOverride: backgroundOverride,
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
    // 600 px wide: the band is 13 design there, so the 3.7 px rim has an
    // opaque pixel to read (a 300 px render antialiases every rim pixel).
    final shot =
        await render(tester, 'strip_duo_2', 'ghost_squad', displayWidth: 600);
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

  testWidgets('multi-stop window colours grade across the band',
      (tester) async {
    final layout = layouts['strip_duo_2']!;
    final win = skins['trick_or_treat']!.raw['window'] as Map;
    final stops = win['colors'] as List;
    expect(stops.length, greaterThan(1), reason: 'skin authors 3 stops');
    final shot = await render(tester, 'strip_duo_2', 'trick_or_treat',
        displayWidth: 600);
    final k = shot.w / layout.canvasW;
    final s = layout.themeSlots![0];
    final y = ((s.y + s.h / 2) * k).round();
    final band = ((win['width'] as num) + (win['rimWidth'] as num)).toDouble() *
            math.min(s.w, s.h) +
        1.0;

    int ch(String hex, int i) =>
        int.parse(hex.substring(1 + i * 2, 3 + i * 2), radix: 16);
    final first = stops.first as String;
    final g0 = ch(first, 1), b0 = ch(first, 2);
    final x0 = (s.x * k).round();
    final span = (band * k).ceil() + 4;

    // Blending the first stop with the white rim stays on one line in RGB:
    // green fixes the blend ratio, so the blue is `b0 + (255 - b0) * t`. The
    // middle stop (#FFD666) sits well below that line, and a band painted in
    // `colors.first` alone can never produce such a pixel.
    var graded = 0;
    for (var x = x0; x <= x0 + span && x < shot.w; x++) {
      final c = shot.rgb(x, y);
      if (c[0] < 240) continue;
      final t = ((c[1] - g0) / (255 - g0)).clamp(0.0, 1.0);
      final blend = b0 + (255 - b0) * t;
      if (c[1] > g0 + 20 && c[2] < blend - 40) graded++;
    }
    expect(graded, greaterThan(0),
        reason: 'the band thickness carries the middle stop, not just '
            'colors.first');
  });
  List<int> channels(Color c) {
    final v = c.toARGB32();
    return [(v >> 16) & 0xFF, (v >> 8) & 0xFF, v & 0xFF];
  }

  void expectColour(List<int> got, Color expected, {int tol = 3}) {
    final want = channels(expected);
    for (var i = 0; i < 3; i++) {
      expect(got[i], closeTo(want[i], tol),
          reason: 'channel $i: got ${got.join(",")} want ${want.join(",")}');
    }
  }

  /// Most frequent colour of a design-space rect (left, top, right, bottom).
  List<int> modal(Shot shot, double scale, double l, double t, double r,
      double b) {
    final counts = <int, int>{};
    final x1 = (r * scale).round().clamp(0, shot.w);
    for (var y = (t * scale).round(); y < (b * scale).round(); y++) {
      for (var x = (l * scale).round(); x < x1; x++) {
        final i = (y * shot.w + x) * 4;
        final v = (shot.rgba[i] << 16) |
            (shot.rgba[i + 1] << 8) |
            shot.rgba[i + 2];
        counts[v] = (counts[v] ?? 0) + 1;
      }
    }
    var best = -1;
    var bestN = -1;
    counts.forEach((v, n) {
      if (n > bestN) {
        bestN = n;
        best = v;
      }
    });
    return [(best >> 16) & 0xFF, (best >> 8) & 0xFF, best & 0xFF];
  }

  testWidgets('themed empty slot tints the body with 7% white',
      (tester) async {
    final layout = layouts['strip_duo_2']!;
    final shot =
        await render(tester, 'strip_duo_2', 'ugly_sweater', displayWidth: 600);
    final k = shot.w / layout.canvasW;
    final s = layout.themeSlots![0];
    // (25%, 25%) of the slot: inside the fill, clear of the centred plus.
    final got = shot.rgb(((s.x + s.w * 0.25) * k).round(),
        ((s.y + s.h * 0.25) * k).round());
    expectColour(
        got,
        Color.alphaBlend(
            const Color(0x12FFFFFF), skins['ugly_sweater']!.background));
    // Capture reference: the default tile reads #B8303B.
    expect(got, [0xB8, 0x30, 0x3B], reason: 'tile matches the capture');
  });

  testWidgets('Latar override replaces the body, keeps the band',
      (tester) async {
    // The 600x1800 canvas must fit the test surface, or the capture clips
    // the footer the body sample lives in.
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final layout = layouts['strip_duo_2']!;
    const override = Color(0xFFFF9F43);
    final shot = await render(tester, 'strip_duo_2', 'ugly_sweater',
        displayWidth: 600, backgroundOverride: override);
    final k = shot.w / layout.canvasW;
    // Body strip between the last slot and the caption: mostly body, plus
    // the skin's dots, so the dominant colour is the overridden body.
    final body = modal(shot, k, 40, 930, 560, 1090);
    expectColour(body, override);
    // The slot band keeps the skin window colour, not the override.
    final s = layout.themeSlots![0];
    final band = shot.rgb(((s.x + s.w / 2) * k).round(), (s.y * k).round());
    final win = skins['ugly_sweater']!.raw['window'] as Map;
    expectColour(band, parseHex((win['colors'] as List).first as String), tol: 6);
  });

  // Legacy (`skins.json`) empty slots, measured on the 12 JemBooth captures:
  // the fill is the background shaded 5% black, corners are square even
  // though the layout authors no `cornerRadius`, the window band is the only
  // edge (no cream ring), and `frame: film` draws no sprocket holes.
  testWidgets('legacy empty slot: shaded fill, square corner, band only',
      (tester) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final layout = layouts['strip_classic_3']!;
    final skin = skins['soft_dots']!;
    // 600 px = 1 px per design unit: the 7 design band straddles the slot
    // edge, and probing a half-pixel scale would only read antialias.
    final shot = await render(tester, 'strip_classic_3', 'soft_dots',
        displayWidth: 600);
    final k = shot.w / layout.canvasW;
    final s = layout.slots[0];
    final bg = parseHex(skin.raw['background'] as String);
    final wantFill = Color.alphaBlend(const Color(0x0D000000), bg);
    // Interior strip clear of the centred plus.
    final fill = modal(shot, k, s.x + s.w * 0.1, s.y + s.h * 0.1,
        s.x + s.w * 0.4, s.y + s.h * 0.35);
    expectColour(fill, wantFill);
    // 12 design inside the top-left corner (past the 7-unit window band,
    // which straddles the edge): a rounded corner would show the background.
    final corner =
        shot.rgb(((s.x + 12) * k).round(), ((s.y + 12) * k).round());
    expectColour(corner, wantFill);
    // The only edge an empty legacy slot paints is the white window band:
    // scanning across the left edge must find it and must not find the cream
    // themed ring.
    final win = skin.raw['window'] as Map;
    final wantBand = channels(parseHex(win['color'] as String?));
    final wantCream = channels(slotFrameCream);
    var band = 0, cream = 0;
    final y = ((s.y + s.h / 2) * k).round();
    for (var dx = -8.0; dx <= 8.0; dx += 0.5) {
      final c = shot.rgb(((s.x + dx) * k).round(), y);
      if (List.generate(3, (i) => (c[i] - wantBand[i]).abs())
          .every((d) => d <= 6)) {
        band++;
      }
      if (List.generate(3, (i) => (c[i] - wantCream[i]).abs())
          .every((d) => d <= 4)) {
        cream++;
      }
    }
    expect(band, greaterThan(0), reason: 'band jendela tidak tergambar');
    expect(cream, 0, reason: 'cincin cream skin tema bocor ke skin legacy');
  });

  testWidgets('legacy film skin draws no sprocket holes', (tester) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final shot = await render(tester, 'strip_classic_3', 'film',
        displayWidth: 300);
    final hole = channels(const Color(0xFFE8E2D5));
    // Top 10% of the canvas: where a film band would paint its holes. The
    // caption pill at the bottom is close to the same cream.
    final rows = (shot.w * 1800 / 600 * 0.1).round();
    var hits = 0;
    for (var i = 0; i < rows * shot.w * 4; i += 4) {
      if ((shot.rgba[i] - hole[0]).abs() <= 12 &&
          (shot.rgba[i + 1] - hole[1]).abs() <= 12 &&
          (shot.rgba[i + 2] - hole[2]).abs() <= 12) {
        hits++;
      }
    }
    expect(hits, 0, reason: 'capture `film` JemBooth tidak punya lubang film');
  });

  test('sticker centers stay outside the slots, sizes stay in data range', () {
    final layout = layouts['strip_classic_3']!;
    final skin = skins['halloween']!;
    final stickers = skin.raw['stickers'] as Map;
    const short = 600.0;
    final slots = [
      for (final s in layout.slots)
        Rect.fromLTWH(s.x, s.y, s.w, s.h),
    ];
    final placed = placeStickers(
      items: stickers['items'] as List,
      stickers: stickers,
      seed: skin.id.hashCode ^ layout.id.hashCode,
      w: layout.canvasW,
      h: layout.canvasH,
      shortSide: short,
      slotRects: slots,
    );
    final max = stickers['max'] as int;
    final lo = (stickers['minSize'] as num) * short;
    final hi = (stickers['maxSize'] as num) * short;
    expect(placed, isNotEmpty);
    expect(placed.length, lessThanOrEqualTo(max));
    for (final p in placed) {
      expect(p.rect.width, closeTo(p.rect.height, 0.01));
      expect(p.rect.width, inInclusiveRange(lo, hi));
      for (final slot in slots) {
        expect(slot.contains(p.rect.center), isFalse,
            reason: 'sticker ${p.shape ?? p.asset} jatuh di dalam slot');
      }
    }
  });
}
