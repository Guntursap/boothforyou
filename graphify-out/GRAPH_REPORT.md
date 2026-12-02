# Graph Report - jembooth  (2026-12-02)

## Corpus Check
- 199 files · ~916,386 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 2070 nodes · 2864 edges · 151 communities (136 shown, 15 thin omitted)
- Extraction: 99% EXTRACTED · 1% INFERRED · 0% AMBIGUOUS · INFERRED: 24 edges (avg confidence: 0.8)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `3bed0ba4`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Windows Plugin Registration
- editor_controller.dart
- macOS Flutter Embedding
- project.dart
- models.dart
- editor_controller_test.dart
- project_grid.dart
- welcome_screen.dart
- picker_card.dart
- export_sheet.dart
- app_providers.dart
- catalogue_repository.dart
- preferences_service.dart
- editor_page.dart
- app_router.dart
- my_application.cc
- main.dart
- template_canvas_view.dart
- lut_filter.dart
- home_screen.dart
- package:flutter_riverpod/flutter_riverpod.dart
- booth_screen.dart
- foto_panel.dart
- slot_geometry.dart
- template_canvas.dart
- LayoutTemplate
- decor_layout.dart
- editor_panel_host.dart
- filter_tile.dart
- export_sheet_body.dart
- slot_tile.dart
- photo_adjust.dart
- strip_thumb.dart
- sticker_layer.dart
- skin_painter.dart
- caption_geometry.dart
- template_layers.dart
- slot_style.dart
- project_menu.dart
- adjust_tools.dart
- adjust_panel.dart
- booth_body.dart
- skin_panel.dart
- slot_content.dart
- photo_cache.dart
- image_loader.dart
- caption_panel.dart
- editor_app_bar.dart
- adjust_tool_strip.dart
- settings_group.dart
- editor_export.dart
- sticker_scene.dart
- booth_rail.dart
- sticker_model.dart
- settings_io.dart
- wWinMain
- sticker_layout.dart
- booth_session.dart
- editor_canvas_area.dart
- slider_action_row.dart
- filter_panel.dart
- canvas_bbox.py
- package:flutter/material.dart
- manifest.json
- dart:io
- foto_tool_bar.dart
- project_preview.dart
- skin_thumb_mini.dart
- skin_carousel.dart
- picker_preview.dart
- basic_rows.dart
- AGENTS.md — Jembooth
- VoidCallback?
- hot_reload.dart
- CustomPainter
- DESIGN_SYSTEM.md — Jembooth
- image_sticker.dart
- empty_state.dart
- die_cut_sticker.dart
- shape_sticker.dart
- booth_camera.dart
- StatelessWidget
- color_section_row.dart
- preview_screen.dart
- plus_mark.dart
- dart:math
- photo_source.dart
- photo_import.dart
- dart:ui
- ../catalogue/models.dart
- Color?
- slot_crop_persist_test.dart
- REUSE_AUDIT.md — Jembooth
- tool_rail.dart
- Linux project-level CMake build configuration
- plain_audit.py
- template_picker_screen.dart
- project_photos.dart
- package:flutter_test/flutter_test.dart
- Catalogue and loadCatalogue provider
- TemplateCanvas
- booth_review_screen.dart
- Map
- MainActivity.kt
- EditorPage and EditorController with panels
- PhotoCapture and booth route
- iOS launch screen customizable assets
- Flutter online documentation and learning resources
- Dart analyzer and linter configuration
- Plan: paritas skin Plain terhadap app original
- photo_cache_test.dart
- REUSE_AUDIT reusability audit
- SkinPainter and SkinBackground
- l10n/strings.dart
- Rect
- String?
- project_store.dart
- project_repository.dart
- home_screen_test.dart
- boothforyou Flutter package manifest
- booth_flow_test.dart
- preview_screen_test.dart
- capture_plain_app.py
- home_format.dart
- Parity loop — state handoff
- caption_pill.dart
- export_size_grid.dart
- filter_strip.dart
- photo_import_test.dart
- foto_entry_view.dart
- State
- strings.dart
- ../../core/catalogue/models.dart
- editor_panel_height_test.dart
- booth_review_flow.dart
- Q: gimana bingkai dan layout pada project ini?
- List
- toggle_row.dart
- Audit: Happy Thanksgiving di SEMUA layout (app asli vs app ini)
- EditorController
- preview.sh
- preview_supervisor.sh
- bool?

## God Nodes (most connected - your core abstractions)
1. `Win32Window` - 22 edges
2. `LayoutTemplate` - 19 edges
3. `SkinDef` - 14 edges
4. `projectsProvider` - 14 edges
5. `_` - 13 edges
6. `prefsServiceProvider` - 12 edges
7. `MessageHandler` - 12 edges
8. `Plan: paritas skin Plain terhadap app original` - 11 edges
9. `Catalogue` - 10 edges
10. `main()` - 10 edges

## Surprising Connections (you probably didn't know these)
- `iOS launch screen customizable assets` --conceptually_related_to--> `Flutter web index HTML shell`  [INFERRED]
  ios/Runner/Assets.xcassets/LaunchImage.imageset/README.md → web/index.html
- `_confirmDelete` --references--> `projectsProvider`  [EXTRACTED]
  lib/features/home/project_tile_menu.dart → lib/data/repositories/project_repository.dart
- `wWinMain()` --calls--> `CreateAndAttachConsole()`  [INFERRED]
  windows/runner/main.cpp → windows/runner/utils.cpp
- `Win32Window::Win32Window()` --calls--> `Destroy`  [INFERRED]
  windows/runner/win32_window.cpp → windows/runner/win32_window.h
- `EditorPage and EditorController with panels` --references--> `flutter_riverpod dependency`  [EXTRACTED]
  docs/REUSE_AUDIT.md → pubspec.yaml

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **** — docs_reuse_audit_imageloader, docs_reuse_audit_templatelayers, docs_reuse_audit_skinbackground, docs_reuse_audit_stickerlayer [INFERRED]

## Communities (151 total, 15 thin omitted)

### Community 0 - "Windows Plugin Registration"
Cohesion: 0.06
Nodes (53): PluginRegistry, Point, Size, unique_ptr, RegisterPlugins(), DartProject, HWND, LPARAM (+45 more)

### Community 1 - "editor_controller.dart"
Cohesion: 0.03
Nodes (62): EditorTool get, LayoutTemplate get, _adjusts, backgroundOverride, _bgOverride, bgPalette, bgSelected, _busy (+54 more)

### Community 2 - "macOS Flutter Embedding"
Cohesion: 0.05
Nodes (35): Any, Cocoa, file_selector_macos, Flutter, FlutterAppDelegate, FlutterImplicitEngineBridge, FlutterImplicitEngineDelegate, FlutterMacOS (+27 more)

### Community 3 - "project.dart"
Cohesion: 0.10
Nodes (20): DateTime, copyWithSkin, copyWithTemplate, create, createdAt, crops, duplicated, filterId (+12 more)

### Community 4 - "models.dart"
Cohesion: 0.04
Nodes (44): Color? get, DateTime start,, double canvasW,, accent, activeAt, align, background, body (+36 more)

### Community 5 - "editor_controller_test.dart"
Cohesion: 0.13
Nodes (14): package:boothforyou/core/catalogue/catalogue_repository.dart, package:boothforyou/core/catalogue/models.dart, package:boothforyou/core/render/photo_adjust.dart, package:boothforyou/features/editor/editor_controller.dart, package:flutter/services.dart, caption, main, main (+6 more)

### Community 6 - "project_grid.dart"
Cohesion: 0.11
Nodes (20): ../../components/project_menu.dart, ../../../components/project_tile.dart, ../../core/catalogue/catalogue_repository.dart, core/env/app_env.dart, ../../core/widgets/rename_project_dialog.dart, ../../../data/models/project.dart, ../home_format.dart, openEditor (+12 more)

### Community 7 - "welcome_screen.dart"
Cohesion: 0.11
Nodes (18): ../../core/theme/app_tokens.dart, build, onMenu, onOpen, preview, ProjectTile, subtitle, title (+10 more)

### Community 8 - "picker_card.dart"
Cohesion: 0.12
Nodes (15): ConsumerWidget, build, catalogue, dressed, env, PickerCard, proOverride, skin (+7 more)

### Community 9 - "export_sheet.dart"
Cohesion: 0.14
Nodes (14): export/export_sheet_body.dart, build, canvasLongest, createState, empty, _ExportOptionsSheet, _ExportOptionsSheetState, format (+6 more)

### Community 10 - "app_providers.dart"
Cohesion: 0.15
Nodes (13): build, code, contains, env, _initial, languageChosenProvider, loadCatalogue, resolveLocale (+5 more)

### Community 11 - "catalogue_repository.dart"
Cohesion: 0.07
Nodes (28): @visibleForTesting, activeEvent, aliases, bingkaiSkins, bundled, _bundledJson, byId, catalogBaseOf (+20 more)

### Community 12 - "preferences_service.dart"
Cohesion: 0.05
Nodes (42): int? get, AppTokens, pad, radiusCard, _, edgeFor, ExportPreset, full (+34 more)

### Community 13 - "editor_page.dart"
Cohesion: 0.06
Nodes (41): ../capture/booth_capture.dart, ../../core/image/photo_import.dart, ../../data/repositories/project_photos.dart, editor_export.dart, projectsProvider, _addFromBooth, _addFromGallery, _booth (+33 more)

### Community 14 - "app_router.dart"
Cohesion: 0.18
Nodes (10): ../../features/capture/booth_screen.dart, ../../features/editor/editor_page.dart, ../../features/editor/template_picker_screen.dart, ../../features/home/home_screen.dart, ../../features/onboarding/language_screen.dart, ../../features/onboarding/welcome_screen.dart, ../../features/settings/settings_screen.dart, GoRouter (+2 more)

### Community 15 - "my_application.cc"
Cohesion: 0.09
Nodes (22): FlPluginRegistry, FlView, GApplication, gboolean, gchar, GObject, GtkApplication, fl_register_plugins() (+14 more)

### Community 16 - "main.dart"
Cohesion: 0.12
Nodes (15): app.dart, AppEnv, catalogUrl, debugOverlay, fromDotEnv, sentryDsn, sentryTracesRate, env (+7 more)

### Community 17 - "template_canvas_view.dart"
Cohesion: 0.07
Nodes (26): caption_geometry.dart, caption_pill.dart, ../../core/render/skin_painter.dart, ../../core/render/sticker_layer.dart, adjusts, backgroundOverride, build, _captionBehindDecor (+18 more)

### Community 18 - "lut_filter.dart"
Cohesion: 0.08
Nodes (24): FragmentProgram?, FragmentShader, Future, ../image/photo_cache.dart, ../image/photo_source.dart, adjust, _build, _bundled (+16 more)

### Community 19 - "home_screen.dart"
Cohesion: 0.14
Nodes (13): ../../components/empty_state.dart, ../../data/repositories/project_repository.dart, data/services/preferences_service.dart, event_promo.dart, maybeShowEventPromo, build, createState, _promoArmed (+5 more)

### Community 20 - "package:flutter_riverpod/flutter_riverpod.dart"
Cohesion: 0.09
Nodes (32): BoothForYouApp, build, routerProvider, exportFormatProvider, exportSizeProvider, localeCodeProvider, prefsServiceProvider, rawLocaleProvider (+24 more)

### Community 21 - "booth_screen.dart"
Cohesion: 0.06
Nodes (32): booth/booth_body.dart, booth/booth_camera.dart, booth/booth_review_flow.dart, booth_session.dart, camera_permission_view.dart, BoothScreen, _BoothScreenState, build (+24 more)

### Community 22 - "foto_panel.dart"
Cohesion: 0.14
Nodes (13): foto/foto_entry_view.dart, foto/foto_tool_bar.dart, build, canRemove, FotoPanel, onBooth, onCrop, onGallery (+5 more)

### Community 23 - "slot_geometry.dart"
Cohesion: 0.15
Nodes (12): bool get, double x, y, w,, cornerRadius, h, isThemed, layout, resolve, rotation (+4 more)

### Community 24 - "template_canvas.dart"
Cohesion: 0.07
Nodes (27): canvas/slot_content.dart, canvas/template_canvas_view.dart, adjusts, _applyCrops, backgroundOverride, build, captionColor, captionText (+19 more)

### Community 25 - "LayoutTemplate"
Cohesion: 0.11
Nodes (18): common/panel_badges.dart, common/panel_tile_bg.dart, common/skin_thumb_mini.dart, LayoutTemplate, active, build, LayoutTile, onTap (+10 more)

### Community 26 - "decor_layout.dart"
Cohesion: 0.10
Nodes (20): decor_size.dart, asset, ax, ay, bandName, color, DecorPlacement, dieCut (+12 more)

### Community 27 - "editor_panel_host.dart"
Cohesion: 0.08
Nodes (25): double?, build, catalogBase, catalogue, _contentHeight, controller, createState, EditorPanelHost (+17 more)

### Community 28 - "filter_tile.dart"
Cohesion: 0.20
Nodes (9): ../../core/filter/lut_filter.dart, ../../core/render/photo_adjust.dart, active, build, crop, filter, FilterTile, onTap (+1 more)

### Community 29 - "export_sheet_body.dart"
Cohesion: 0.18
Nodes (10): export_size_grid.dart, build, canvasLongest, empty, ExportSheetBody, format, onFormat, onSave (+2 more)

### Community 30 - "slot_tile.dart"
Cohesion: 0.07
Nodes (26): GestureScaleEndCallback?, GestureScaleStartCallback?, GestureScaleUpdateCallback?, SlotStyle, build, child, color, filled (+18 more)

### Community 31 - "photo_adjust.dart"
Cohesion: 0.11
Nodes (17): brightness, contrast, copyWith, decode, dx, dy, grain, intensity (+9 more)

### Community 32 - "strip_thumb.dart"
Cohesion: 0.11
Nodes (17): ../../core/image/image_loader.dart, double get, build, catalogBase, height, loader, locale, mode (+9 more)

### Community 33 - "sticker_layer.dart"
Cohesion: 0.11
Nodes (17): ../image/image_loader.dart, _assets, build, catalogBase, createState, _defaults, didUpdateWidget, initState (+9 more)

### Community 34 - "skin_painter.dart"
Cohesion: 0.11
Nodes (17): backgroundOverride, build, _bundled, createState, didUpdateWidget, initState, layout, _load (+9 more)

### Community 35 - "caption_geometry.dart"
Cohesion: 0.11
Nodes (17): bands, cap, cx, cy, designH, designW, dxx, dyy (+9 more)

### Community 36 - "template_layers.dart"
Cohesion: 0.11
Nodes (19): build, catalogBase, createState, _defaults, didUpdateWidget, images, _imgs, initState (+11 more)

### Community 37 - "slot_style.dart"
Cohesion: 0.07
Nodes (26): BorderRadius, border, fillColor, frameBand, frameColor, frameWidth, kPlainPlusBar, kPlainPlusColor (+18 more)

### Community 38 - "project_menu.dart"
Cohesion: 0.12
Nodes (15): IconData, build, danger, icon, item, label, ProjectMenuItem, _ProjectMenuRow (+7 more)

### Community 39 - "adjust_tools.dart"
Cohesion: 0.12
Nodes (16): AdjustTool, adjustTools, _brightness, _contrast, _grain, icon, labelKey, _saturation (+8 more)

### Community 40 - "adjust_panel.dart"
Cohesion: 0.15
Nodes (13): adjust/adjust_tool_strip.dart, adjust/adjust_tools.dart, common/slider_action_row.dart, PhotoAdjust, adjust, AdjustPanel, _AdjustPanelState, build (+5 more)

### Community 41 - "booth_body.dart"
Cohesion: 0.09
Nodes (21): booth_preview.dart, booth_rail.dart, booth_shutter.dart, BoothBody, boothTimerChoices, build, controller, count (+13 more)

### Community 42 - "skin_panel.dart"
Cohesion: 0.12
Nodes (15): common/caption_swatch_preview.dart, common/color_section_row.dart, activeSkinId, bgOptions, bgSelected, build, captionPreview, captionPreviewColor (+7 more)

### Community 43 - "slot_content.dart"
Cohesion: 0.12
Nodes (16): acc, base, buildPhotoContent, clear, content, cropOf, _crops, end (+8 more)

### Community 44 - "photo_cache.dart"
Cohesion: 0.13
Nodes (14): image_loader.dart, _blank, clear, coverCrop, _crop, _full, _lut, maxCropEntries (+6 more)

### Community 45 - "image_loader.dart"
Cohesion: 0.16
Nodes (13): AssetImageLoader, bundled, BundledImageLoader, _cachedFile, catalogBase, CatalogueImageLoader, clear, codec (+5 more)

### Community 46 - "caption_panel.dart"
Cohesion: 0.22
Nodes (8): common/toggle_row.dart, build, CaptionPanel, controller, onTextChanged, show, useDate, TextEditingController

### Community 47 - "editor_app_bar.dart"
Cohesion: 0.14
Nodes (13): build, busy, canUndo, EditorAppBar, onBack, onExport, onRename, onUndo (+5 more)

### Community 48 - "adjust_tool_strip.dart"
Cohesion: 0.15
Nodes (11): adjust_tools.dart, active, AdjustToolStrip, build, onPick, build, CategoryChips, labels (+3 more)

### Community 49 - "settings_group.dart"
Cohesion: 0.40
Nodes (4): build, children, SettingsGroup, title

### Community 50 - "editor_export.dart"
Cohesion: 0.10
Nodes (18): basic_rows.dart, ../../core/export/strip_exporter.dart, export_sheet.dart, choice, exportEditor, layout, longest, preset (+10 more)

### Community 51 - "sticker_scene.dart"
Cohesion: 0.15
Nodes (12): decor_layout.dart, die_cut_sticker.dart, image_sticker.dart, assets, build, _decor, layout, scale (+4 more)

### Community 52 - "booth_rail.dart"
Cohesion: 0.14
Nodes (13): FlashMode, BoothRail, BoothRailButton, build, flash, framesLeft, icon, label (+5 more)

### Community 53 - "sticker_model.dart"
Cohesion: 0.17
Nodes (11): asset, BandScale, color, designH, dxx, dyy, fromSkin, PlacedSticker (+3 more)

### Community 54 - "settings_io.dart"
Cohesion: 0.15
Nodes (12): appVersionLabel, clearTempCache, _dirBytes, openExternalUrl, settingsPrivacyUrl, settingsStoreUrl, settingsTermsUrl, storageUsedLabel (+4 more)

### Community 55 - "wWinMain"
Cohesion: 0.24
Nodes (9): _In_, _In_opt_, vector, wWinMain(), string, wchar_t, CreateAndAttachConsole(), GetCommandLineArguments() (+1 more)

### Community 56 - "sticker_layout.dart"
Cohesion: 0.17
Nodes (11): count, density, max, maxSize, minSize, out, placeStickers, rnd (+3 more)

### Community 57 - "booth_session.dart"
Cohesion: 0.29
Nodes (6): Duration, gap, out, runBoothCapture, whiteFlash, return

### Community 58 - "editor_canvas_area.dart"
Cohesion: 0.22
Nodes (8): ../../core/image/photo_source.dart, GlobalKey, boundaryKey, build, catalogBase, controller, EditorCanvasArea, exporting

### Community 59 - "slider_action_row.dart"
Cohesion: 0.18
Nodes (10): EdgeInsetsGeometry, actions, build, leading, max, min, onChanged, padding (+2 more)

### Community 60 - "filter_panel.dart"
Cohesion: 0.17
Nodes (11): common/select_hint.dart, filter/filter_strip.dart, activeId, build, crop, FilterPanel, filters, hasSelection (+3 more)

### Community 61 - "canvas_bbox.py"
Cohesion: 0.05
Nodes (56): _cream_hits(), cream_mask(), delta(), edge_coverage(), edge_scan(), _frame_edges(), frame_rect(), label() (+48 more)

### Community 62 - "package:flutter/material.dart"
Cohesion: 0.13
Nodes (10): buildAppTheme, scheme, panelTileBg, build, SelectHint, build, ProBadge, build (+2 more)

### Community 63 - "manifest.json"
Cohesion: 0.18
Nodes (10): background_color, description, display, icons, name, orientation, prefer_related_applications, short_name (+2 more)

### Community 64 - "dart:io"
Cohesion: 0.24
Nodes (8): ../../core/image/photo_capture.dart, dart:io, capture, GalleryPhotoCapture, PhotoCapture, BoothPhotoCapture, capture, photo_import.dart

### Community 65 - "foto_tool_bar.dart"
Cohesion: 0.20
Nodes (9): foto_tool_button.dart, build, FotoToolBar, onCrop, onMirror, onRemove, onReplace, onReset (+1 more)

### Community 66 - "project_preview.dart"
Cohesion: 0.22
Nodes (8): build, catalogBase, filter, ProjectPreview, ProjectPreviewMissing, skin, template, ../../widgets/template_canvas.dart

### Community 67 - "skin_thumb_mini.dart"
Cohesion: 0.18
Nodes (10): SkinDef, build, captionColor, captionText, catalogBase, h, layout, skin (+2 more)

### Community 68 - "skin_carousel.dart"
Cohesion: 0.20
Nodes (9): activeSkinId, build, captionPreview, captionPreviewColor, catalogBase, layout, SkinCarousel, skins (+1 more)

### Community 69 - "picker_preview.dart"
Cohesion: 0.20
Nodes (9): FilterDef, build, catalogBase, dressed, filter, PickerPreview, skin, template (+1 more)

### Community 70 - "basic_rows.dart"
Cohesion: 0.20
Nodes (9): build, icon, onTap, SettingsNavRow, SettingsValueRow, subtitle, subtitleBold, title (+1 more)

### Community 71 - "AGENTS.md — Jembooth"
Cohesion: 0.20
Nodes (9): AGENTS.md — Jembooth, Don't, Konvensi wajib, Perintah, Peta arsitektur, Prinsip desain, Reusability contract (wajib untuk komponen baru/ubah), Router gate (`lib/core/router/app_router.dart`) (+1 more)

### Community 72 - "VoidCallback?"
Cohesion: 0.12
Nodes (13): BoothShutter, build, onTap, build, CameraPermissionView, onRetry, build, onTap (+5 more)

### Community 73 - "hot_reload.dart"
Cohesion: 0.06
Nodes (35): Completer, 3, add, all, appId, _childrenOf, cmd, deadline (+27 more)

### Community 74 - "CustomPainter"
Cohesion: 0.22
Nodes (9): CustomPainter, _LutPainter, SkinPainter, SilhouettePainter, _PlusPainter, _SlotBandPainter, _DressedPainter, _SchematicPainter (+1 more)

### Community 75 - "DESIGN_SYSTEM.md — Jembooth"
Cohesion: 0.25
Nodes (7): Aturan tambah komponen baru, Canvas / strip (bukan Material standar), DESIGN_SYSTEM.md — Jembooth, Foto / filter, Komponen standar, Token angka (`AppTokens`), Warna

### Community 76 - "image_sticker.dart"
Cohesion: 0.25
Nodes (7): Image, build, image, ImagePainter, ImageSticker, paint, shouldRepaint

### Community 77 - "empty_state.dart"
Cohesion: 0.25
Nodes (7): actionLabel, build, EmptyState, illustration, onAction, subtitle, title

### Community 78 - "die_cut_sticker.dart"
Cohesion: 0.25
Nodes (7): build, child, color, DieCutSticker, image, paint, shouldRepaint

### Community 79 - "shape_sticker.dart"
Cohesion: 0.22
Nodes (8): build, color, paint, shape, ShapePainter, ShapeSticker, shouldRepaint, shape_paths.dart

### Community 80 - "booth_camera.dart"
Cohesion: 0.15
Nodes (12): CameraController?, BoothCameraStart, controller, denied, lenses, nextFlashMode, order, startBoothCamera (+4 more)

### Community 81 - "StatelessWidget"
Cohesion: 0.12
Nodes (16): build, ExportFormatCard, ExportSizeCard, onTap, selected, sub, title, build (+8 more)

### Community 82 - "color_section_row.dart"
Cohesion: 0.25
Nodes (7): build, colors, ColorSectionRow, selected, title, trailing, Widget?

### Community 83 - "preview_screen.dart"
Cohesion: 0.07
Nodes (27): dart:async, ../editor/editor_controller.dart, _all, _allIndex, _allLayout, _allTimer, _boundary, build (+19 more)

### Community 84 - "plus_mark.dart"
Cohesion: 0.20
Nodes (9): bar, build, color, core, paint, PlusMark, rounded, shouldRepaint (+1 more)

### Community 85 - "dart:math"
Cohesion: 0.29
Nodes (6): dart:math, authoredW, ay, hh, responsiveDecorSize, ww

### Community 86 - "photo_source.dart"
Cohesion: 0.29
Nodes (6): ImageProvider, file, image, key, memory, PhotoSource

### Community 87 - "photo_import.dart"
Cohesion: 0.29
Nodes (6): cropToAspect, files, importFromGallery, take, package:image_cropper/image_cropper.dart, package:image_picker/image_picker.dart

### Community 88 - "dart:ui"
Cohesion: 0.25
Nodes (7): dart:ui, drawHeart, drawSparkle, drawStar, h, path, w

### Community 89 - "../catalogue/models.dart"
Cohesion: 0.33
Nodes (5): ../catalogue/models.dart, decor, items, resolveStickerAssets, stickers

### Community 90 - "Color?"
Cohesion: 0.33
Nodes (5): Color?, build, CaptionSwatchPreview, color, text

### Community 91 - "slot_crop_persist_test.dart"
Cohesion: 0.20
Nodes (8): dart:typed_data, capture, StripExporter, package:boothforyou/core/filter/lut_filter.dart, package:boothforyou/core/image/photo_source.dart, package:flutter/rendering.dart, main, _png

### Community 92 - "REUSE_AUDIT.md — Jembooth"
Cohesion: 0.33
Nodes (5): Data / service, REUSE_AUDIT.md — Jembooth, Screen (dominan tidak reusable — wajar, tapi harus tipis), Urutan Fase B (selesai semua), Widget / render

### Community 93 - "tool_rail.dart"
Cohesion: 0.33
Nodes (5): ../editor_controller.dart, EditorTool, build, tool, ToolRail

### Community 94 - "Linux project-level CMake build configuration"
Cohesion: 0.47
Nodes (6): Linux project-level CMake build configuration, Linux Flutter library CMake build steps, Linux runner executable CMake target, Windows project-level CMake build configuration, Windows Flutter library CMake build steps, Windows runner executable CMake target

### Community 95 - "plain_audit.py"
Cohesion: 0.13
Nodes (26): _audit_layout(), _card_bbox(), _corner_radius(), _delta(), _fmt(), _joined_runs(), _layout_iou(), _layout_max() (+18 more)

### Community 96 - "template_picker_screen.dart"
Cohesion: 0.13
Nodes (18): ConsumerState, ConsumerStatefulWidget, catalogueProvider, envProvider, build, _category, createState, env (+10 more)

### Community 97 - "project_photos.dart"
Cohesion: 0.11
Nodes (17): Directory, copy, delete, _dir, _existing, _ext, load, open (+9 more)

### Community 98 - "package:flutter_test/flutter_test.dart"
Cohesion: 0.16
Nodes (12): dart:convert, package:boothforyou/data/models/export_preset.dart, package:boothforyou/data/models/project.dart, package:boothforyou/data/repositories/project_store.dart, package:boothforyou/features/editor/editor_page.dart, package:flutter_test/flutter_test.dart, _env, main (+4 more)

### Community 99 - "Catalogue and loadCatalogue provider"
Cohesion: 0.40
Nodes (5): Catalogue and loadCatalogue provider, ImageLoader abstraction (AssetImageLoader, CatalogueImageLoader, BundledImageLoader), ProjectsNotifier and ProjectStore, TemplateLayers widget, shared_preferences dependency

### Community 100 - "TemplateCanvas"
Cohesion: 0.40
Nodes (5): PhotoSource and PhotoImageCache, StickerLayer, StripExporter, StripThumb and MiniStripThumb merge, TemplateCanvas

### Community 101 - "booth_review_screen.dart"
Cohesion: 0.15
Nodes (13): accept, BoothReviewScreen, _BoothReviewScreenState, build, createState, dispose, files, _index (+5 more)

### Community 102 - "Map"
Cohesion: 0.50
Nodes (3): pickerCategoryKeys, pickerChipOrder, Map

### Community 112 - "Plan: paritas skin Plain terhadap app original"
Cohesion: 0.13
Nodes (14): Batasan yang sudah diketahui (jangan diulang), Catatan implementasi, Checklist eksekusi, Commit, Fase 1 — harness + alat ukur, Fase 2 — caption, Fase 3 — chrome plain, Fase 4 — verifikasi & commit (+6 more)

### Community 113 - "photo_cache_test.dart"
Cohesion: 0.13
Nodes (14): package:boothforyou/core/image/photo_cache.dart, aspect, bytes, c, fromARGB, i, img, main (+6 more)

### Community 116 - "l10n/strings.dart"
Cohesion: 0.16
Nodes (11): core/router/app_router.dart, core/theme/app_theme.dart, data/providers/app_providers.dart, features/preview/preview_screen.dart, l10n/strings.dart, c, showRenameProjectDialog, build (+3 more)

### Community 120 - "project_store.dart"
Cohesion: 0.18
Nodes (12): Project, key, load, MemoryProjectStore, ProjectStore, _rows, save, SharedPrefsProjectStore (+4 more)

### Community 121 - "project_repository.dart"
Cohesion: 0.15
Nodes (12): build, byId, create, duplicate, _patch, remove, rename, setSkin (+4 more)

### Community 122 - "home_screen_test.dart"
Cohesion: 0.19
Nodes (11): package:boothforyou/app.dart, package:boothforyou/core/env/app_env.dart, package:boothforyou/data/providers/app_providers.dart, package:boothforyou/data/services/preferences_service.dart, package:boothforyou/features/home/home_screen.dart, package:boothforyou/features/onboarding/language_screen.dart, package:shared_preferences/shared_preferences.dart, main (+3 more)

### Community 124 - "booth_flow_test.dart"
Cohesion: 0.17
Nodes (11): int? count,
  int, package:boothforyou/features/capture/booth/booth_body.dart, package:boothforyou/features/capture/booth_review_screen.dart, package:boothforyou/widgets/canvas/slot_content.dart, _host, main, _png, running (+3 more)

### Community 125 - "preview_screen_test.dart"
Cohesion: 0.17
Nodes (10): Catalogue, package:boothforyou/features/preview/preview_screen.dart, package:boothforyou/widgets/template_canvas.dart, bundled, main, pumpPreview, _layout, main (+2 more)

### Community 126 - "capture_plain_app.py"
Cohesion: 0.35
Nodes (11): adb(), atomic_write(), expected_ids(), load_index(), main(), now_iso(), parse_ids(), preview() (+3 more)

### Community 127 - "home_format.dart"
Cohesion: 0.18
Nodes (10): day, dd, diff, editedLabel, mm, now, null, skinOf (+2 more)

### Community 128 - "Parity loop — state handoff"
Cohesion: 0.20
Nodes (9): Code changes (committed together with this note), Data, Findings that cost the most time, Goal, Parity loop — state handoff, Rules learned the hard way, Tools, What is left, in order (+1 more)

### Community 129 - "caption_pill.dart"
Cohesion: 0.20
Nodes (9): CaptionDef, accent, build, caption, CaptionPill, colorOverride, plateColor, scale (+1 more)

### Community 130 - "export_size_grid.dart"
Cohesion: 0.22
Nodes (8): ../../../data/models/export_preset.dart, export_option_cards.dart, build, canvasLongest, _edge, ExportSizeGrid, onSize, sizeId

### Community 131 - "filter_strip.dart"
Cohesion: 0.22
Nodes (8): filter_tile.dart, SlotCrop, activeId, build, crop, filters, FilterStrip, photo

### Community 132 - "photo_import_test.dart"
Cohesion: 0.22
Nodes (8): ImagePickerPlatform, MockPlatformInterfaceMixin, package:boothforyou/core/image/photo_import.dart, package:image_picker_platform_interface/image_picker_platform_interface.dart, package:plugin_platform_interface/plugin_platform_interface.dart, _FakePicker, getMultiImageWithOptions, main

### Community 133 - "foto_entry_view.dart"
Cohesion: 0.22
Nodes (8): int?, build, canRemove, FotoEntryView, onBooth, onGallery, onRemove, selected

### Community 134 - "State"
Cohesion: 0.32
Nodes (8): FilteredPhoto, _FilteredPhotoState, SkinBackground, _SkinBackgroundState, StickerLayer, _StickerLayerState, State, StatefulWidget

### Community 135 - "strings.dart"
Cohesion: 0.25
Nodes (7): appLocales, lang, languageNames, m, _strings, tr, package:flutter/widgets.dart

### Community 136 - "../../core/catalogue/models.dart"
Cohesion: 0.29
Nodes (6): ../../core/catalogue/models.dart, layout/layout_tile.dart, activeId, build, LayoutPanel, templates

### Community 137 - "editor_panel_height_test.dart"
Cohesion: 0.29
Nodes (6): package:boothforyou/features/editor/widgets/editor_panel_host.dart, bundled, main, panelHeight, phone, pump

### Community 138 - "booth_review_flow.dart"
Cohesion: 0.33
Nodes (5): ../booth_review_screen.dart, of, openBoothReview, showCaptureFailed, BoothReviewResult

### Community 139 - "Q: gimana bingkai dan layout pada project ini?"
Cohesion: 0.40
Nodes (4): Answer, Outcome, Q: gimana bingkai dan layout pada project ini?, Source Nodes

### Community 140 - "List"
Cohesion: 0.40
Nodes (5): ProjectsNotifier, _save, projectStoreProvider, List, Notifier

### Community 141 - "toggle_row.dart"
Cohesion: 0.40
Nodes (4): build, label, ToggleRow, value

### Community 142 - "Audit: Happy Thanksgiving di SEMUA layout (app asli vs app ini)"
Cohesion: 0.40
Nodes (4): Audit: Happy Thanksgiving di SEMUA layout (app asli vs app ini), Bug kode yang ditemukan & diperbaiki sesi ini, Cakupan: 100/100 layout, dua sisi, Selisih yang masih ada (bukan struktural)

## Knowledge Gaps
- **1207 isolated node(s):** `illustration`, `title`, `subtitle`, `actionLabel`, `onAction` (+1202 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **15 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `LayoutTemplate` connect `LayoutTemplate` to `strip_thumb.dart`, `sticker_layer.dart`, `skin_painter.dart`, `editor_controller.dart`, `models.dart`, `skin_thumb_mini.dart`, `skin_carousel.dart`, `picker_preview.dart`, `picker_card.dart`, `project_preview.dart`, `skin_panel.dart`, `template_layers.dart`, `editor_page.dart`, `template_canvas_view.dart`, `sticker_scene.dart`, `slot_geometry.dart`, `template_canvas.dart`?**
  _High betweenness centrality (0.018) - this node is a cross-community bridge._
- **Why does `SkinDef` connect `skin_thumb_mini.dart` to `sticker_layer.dart`, `skin_painter.dart`, `editor_controller.dart`, `models.dart`, `picker_preview.dart`, `project_preview.dart`, `picker_card.dart`, `template_canvas_view.dart`, `sticker_scene.dart`, `slot_geometry.dart`, `template_canvas.dart`, `LayoutTemplate`, `photo_adjust.dart`?**
  _High betweenness centrality (0.014) - this node is a cross-community bridge._
- **What connects `illustration`, `title`, `subtitle` to the rest of the system?**
  _1207 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Windows Plugin Registration` be split into smaller, more focused modules?**
  _Cohesion score 0.0597567424643046 - nodes in this community are weakly interconnected._
- **Should `editor_controller.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.031746031746031744 - nodes in this community are weakly interconnected._
- **Should `macOS Flutter Embedding` be split into smaller, more focused modules?**
  _Cohesion score 0.04846938775510204 - nodes in this community are weakly interconnected._
- **Should `project.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.09523809523809523 - nodes in this community are weakly interconnected._