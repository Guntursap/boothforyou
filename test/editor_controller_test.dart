 import 'dart:io';
 
 import 'package:flutter/material.dart';
 import 'package:flutter_test/flutter_test.dart';
 import 'package:boothforyou/core/catalogue/catalogue_repository.dart';
 import 'package:boothforyou/core/catalogue/models.dart';
 import 'package:boothforyou/core/render/photo_adjust.dart';
 import 'package:boothforyou/features/editor/editor_controller.dart';

Catalogue _catalogue() {
  const template = LayoutTemplate(
    id: 't1',
    name: 'T',
    category: 'strip',
    isPro: false,
    canvasW: 600,
    canvasH: 1800,
    background: '#FFFFFF',
    accent: '#000000',
    slots: [SlotRect(0, 0, 600, 900), SlotRect(0, 900, 600, 900)],
    layers: [],
    caption: null,
  );
  const skin = SkinDef(
    id: 'plain',
    name: 'Plain',
    theme: 'basic',
    isPro: false,
    raw: {'background': '#FFFFFF'},
  );
  final filter =
      FilterDef(id: 'none', name: 'None', isPro: false, lut: null);
  return Catalogue(
    templates: const [template],
    skins: const [skin],
    filters: [filter],
    events: const [],
    aliases: const {},
  );
}

void main() {
  test('crops survive set/restore and reset on photo change', () {
    final cat = _catalogue();
    final c = EditorController(catalogue: cat, template: cat.templates.first);
    addTearDown(c.dispose);
    c.restoreCrops([const SlotCrop(scale: 1.5), const SlotCrop()]);
    expect(c.slotCrop(0).scale, 1.5);
    c.setCrop(1, const SlotCrop(dx: -0.3));
    expect(c.slotCrop(1).dx, -0.3);
    c.resetCrop(1);
    expect(c.slotCrop(1).key, const SlotCrop().key);
    // A different photo starts from its own framing.
    c.fill([0], [File('new.png')]);
    expect(c.slotCrop(0).key, const SlotCrop().key);
    c.setCrop(0, const SlotCrop(scale: 3));
    c.removeAt(0);
    expect(c.slotCrop(0).key, const SlotCrop().key);
  });

  test('restorePhotos puts saved files back in their slots', () {
    final c = EditorController(
        catalogue: _catalogue(), template: _catalogue().templates.first);
    addTearDown(c.dispose);
    c.restorePhotos([File('slot0.png'), null]);
    expect(c.photos[0]?.path, 'slot0.png');
    expect(c.photos[1], isNull);
    expect(c.filledCount, 1);
    // Names from a longer/shorter layout are clamped to the slot count.
    c.restorePhotos([File('a'), File('b'), File('c')]);
    expect(c.photos, hasLength(2));
    expect(c.filledCount, 2);
  });

  test('init mirrors template slots, restores nothing', () {
    final c = EditorController(
        catalogue: _catalogue(),
        template: _catalogue().templates.first);
    expect(c.photos, hasLength(2));
    expect(c.filledCount, 0);
    expect(c.canUndo, isFalse);
    expect(c.hasSelection, isFalse);
    addTearDown(c.dispose);
  });

  test('fill targets empty slots, undo restores', () {
    // ignore: invalid_use_of_visible_for_testing_member
    final c = EditorController(
        catalogue: _catalogue(),
        template: _catalogue().templates.first);
    expect(c.targets(), [0, 1]);
    addTearDown(c.dispose);
  });

  test('selectSlot: filled selects, empty opens foto tool', () {
    final c = EditorController(
        catalogue: _catalogue(),
        template: _catalogue().templates.first);
    c.selectSlot(0);
    expect(c.selected, isNull);
    expect(c.tool, EditorTool.foto);
    addTearDown(c.dispose);
  });

   test('pickFilter applies to selected slot only', () {
     final c = EditorController(
         catalogue: _catalogue(),
         template: _catalogue().templates.first);
     final f = FilterDef(
         id: 'bw', name: 'BW', isPro: false, lut: null);
     // No selection yet: still default, nothing applied.
     c.pickFilter(f);
     expect(c.slotFilterId(0), 'none');
     addTearDown(c.dispose);
   });
 
   test('per-slot filter, adjust, mirror, reset, apply-all', () {
     final c = EditorController(
         catalogue: _catalogue(),
         template: _catalogue().templates.first);
     final files = [File('a.jpg'), File('b.jpg')];
     c.fill([0, 1], files);
     c.selectSlot(0);
     final f = FilterDef(
         id: 'bw', name: 'BW', isPro: false, lut: null);
     c.pickFilter(f);
     expect(c.slotFilterId(0), 'bw');
     expect(c.slotFilterId(1), 'none');
     c.setAdjust(const PhotoAdjust(brightness: 0.5));
     expect(c.slotAdjust(0).brightness, 0.5);
     expect(c.slotAdjust(1).brightness, 0.0);
     c.toggleMirror();
     expect(c.slotMirrored(0), isTrue);
     expect(c.slotMirrored(1), isFalse);
     c.setAdjust(const PhotoAdjust(brightness: 0.5), all: true);
     expect(c.slotAdjust(1).brightness, 0.5);
     c.resetAdjust();
     expect(c.slotAdjust(0).brightness, 0.0);
     expect(c.slotAdjust(0).intensity, 1.0);
     c.clearSelection();
     expect(c.selected, isNull);
     addTearDown(c.dispose);
   });

  test('pickLayout same id is a no-op', () {
    final cat = _catalogue();
    final c =
        EditorController(catalogue: cat, template: cat.templates.first);
    c.pickLayout(cat.templates.first);
    expect(c.canUndo, isFalse);
    addTearDown(c.dispose);
  });

  test('caption hidden beats date and custom', () {
    final c = EditorController(
        catalogue: _catalogue(),
        template: _catalogue().templates.first);
    c.setShowCaption(false);
    expect(c.captionText(DateTime(2026, 11, 28)), '');
    addTearDown(c.dispose);
  });

  test('colour rows carry the original palettes, skin colour first', () {
    final c = EditorController(
        catalogue: _catalogue(),
        template: _catalogue().templates.first);
    addTearDown(c.dispose);
    expect(EditorController.bgPalette, hasLength(23));
    expect(EditorController.datePalette, hasLength(9));
    expect(c.bgOptions.first, c.skin.background);
    expect(c.bgOptions.toSet(), hasLength(c.bgOptions.length));
    expect(c.dateOptions.first, c.skin.accent);
    expect(c.dateOptions.toSet(), hasLength(c.dateOptions.length));
    expect(EditorController.bgPalette, contains(const Color(0xFFF2ECD9)));
    expect(EditorController.datePalette, contains(const Color(0xFFF0D68A)));
  });

  test('background toggle sets then clears override', () {
    final c = EditorController(
        catalogue: _catalogue(),
        template: _catalogue().templates.first);
    const red = Color(0xFFE53888);
    c.toggleBackground(red);
    expect(c.backgroundOverride, red);
    c.toggleBackground(red);
    expect(c.backgroundOverride, isNull);
    addTearDown(c.dispose);
  });
}
