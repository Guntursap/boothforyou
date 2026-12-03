# Graph Report - jembooth  (2026-11-30)

## Corpus Check
- Large corpus: 1147 files · ~1,188,922 words. Semantic extraction will be expensive (many Claude tokens). Consider running on a subfolder.

## Summary
- 1720 nodes · 2629 edges · 124 communities (107 shown, 17 thin omitted)
- Extraction: 99% EXTRACTED · 1% INFERRED · 0% AMBIGUOUS · INFERRED: 24 edges (avg confidence: 0.8)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- Windows Plugin Registration
- Editor Controller State
- macOS Flutter Embedding
- Project Data Model
- Catalogue Data Models
- Dart Package Imports
- Home And Projects
- Onboarding And Locale
- Editor Page Wiring
- Photo Rendering Widgets
- Environment Config
- Catalogue Repository
- Design Tokens
- Photo Capture And Export
- App Routes And Screens
- Linux Flutter Embedding
- App Bootstrap
- Skin Panel Painting
- LUT Filter Shader
- Project Tile Menu
- Settings And Preferences
- Booth Capture Flow
- Photo Panel Actions
- Design Tokens
- Template Canvas
- Skin Picker Panel
- Sticker Decor Placement
- Photo Capture And Export
- Filter Picker Panel
- Community 63
- Community 22
- Photo Grading Model
- Strip Thumbnails
- Sticker Layer Assets
- Image Loading Cache
- Community 29
- Template Layer Overlays
- Community 32
- Project Card Menu
- Community 37
- Adjust Panel
- Community 38
- Skin Picker Panel
- Template Canvas
- Photo Cache Store
- Catalogue Repository
- Caption Panel
- Community 48
- Community 92
- Photo Capture And Export
- Photo Capture And Export
- Sticker Scene
- Booth Capture Flow
- Sticker Model
- Settings And Preferences
- Windows Native Runner
- Sticker Placement
- Booth Capture Flow
- Editor State Base
- Community 62
- Filter Picker Panel
- Photo Capture And Export
- Theme And Dialogs
- Web App Manifest
- Photo Import Pipeline
- Community 71
- Template Picker
- Template Picker
- Community 76
- Template Picker
- Community 77
- Agent Working Agreement
- Project Tile Menu
- Photo Capture And Export
- Custom Painters
- Design System Doc
- Sticker Painting
- Project Tile Menu
- Sticker Painting
- Sticker Painting
- Community 88
- Shared Panel Widgets
- Project Tile Menu
- Community 77
- Community 90
- Sticker Decor Placement
- Photo Source Model
- Photo Import Pipeline
- Sticker Layer
- Sticker Assets
- Skin Picker Panel
- Sticker Painting
- Reuse Audit Doc
- Localization Strings
- Desktop CMake Builds
- Community 104
- Booth Capture Flow
- Booth Capture Flow
- Community 105
- Shared Abstractions
- Canvas Render Pipeline
- Photo Import Pipeline
- Catalogue Repository
- Android MainActivity
- Riverpod Wiring
- Routing Dependency
- iOS Launch Assets
- Flutter Starter Docs
- Lint Configuration
- Template Picker
- Stray Class Token
- Reuse Audit Concept
- SkinPainter Concept
- FilterDef Accessor
- Rect Type
- Nullable String Type
- Printing Dependency
- Caption Panel
- PhotoAdjust Accessor
- Package Manifest Node

## God Nodes (most connected - your core abstractions)
1. `LayoutTemplate` - 44 edges
2. `Win32Window` - 22 edges
3. `_` - 16 edges
4. `SkinDef` - 14 edges
5. `Catalogue` - 13 edges
6. `MessageHandler` - 12 edges
7. `FlutterWindow` - 10 edges
8. `Create` - 10 edges
9. `WndProc` - 10 edges
10. `MessageHandler` - 9 edges

## Surprising Connections (you probably didn't know these)
- `iOS launch screen customizable assets` --conceptually_related_to--> `Flutter web index HTML shell`  [INFERRED]
  ios/Runner/Assets.xcassets/LaunchImage.imageset/README.md → web/index.html
- `Win32Window::Win32Window()` --calls--> `Destroy`  [INFERRED]
  windows/runner/win32_window.cpp → windows/runner/win32_window.h
- `wWinMain()` --calls--> `CreateAndAttachConsole()`  [INFERRED]
  windows/runner/main.cpp → windows/runner/utils.cpp
- `ProjectsNotifier and ProjectStore` --references--> `shared_preferences dependency`  [EXTRACTED]
  docs/REUSE_AUDIT.md → pubspec.yaml
- `EditorPage and EditorController with panels` --references--> `flutter_riverpod dependency`  [EXTRACTED]
  docs/REUSE_AUDIT.md → pubspec.yaml

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **** — docs_reuse_audit_imageloader, docs_reuse_audit_templatelayers, docs_reuse_audit_skinbackground, docs_reuse_audit_stickerlayer [INFERRED]

## Communities (124 total, 17 thin omitted)

### Community 0 - "Windows Plugin Registration"
Cohesion: 0.06
Nodes (53): PluginRegistry, Point, Size, unique_ptr, RegisterPlugins(), DartProject, HWND, LPARAM (+45 more)

### Community 1 - "Editor Controller State"
Cohesion: 0.04
Nodes (55): EditorTool get, LayoutTemplate get, _adjusts, backgroundOverride, _bgOverride, bgPalette, bgSelected, _busy (+47 more)

### Community 2 - "macOS Flutter Embedding"
Cohesion: 0.05
Nodes (35): Any, Cocoa, file_selector_macos, Flutter, FlutterAppDelegate, FlutterImplicitEngineBridge, FlutterImplicitEngineDelegate, FlutterMacOS (+27 more)

### Community 3 - "Project Data Model"
Cohesion: 0.05
Nodes (45): dart:convert, DateTime, copyWithSkin, copyWithTemplate, create, createdAt, duplicated, filterId (+37 more)

### Community 4 - "Catalogue Data Models"
Cohesion: 0.05
Nodes (42): Color get, DateTime start,, double canvasW,, accent, activeAt, align, background, body (+34 more)

### Community 5 - "Dart Package Imports"
Cohesion: 0.06
Nodes (33): Catalogue, CaptionDef, LayoutTemplate, accent, build, caption, CaptionPill, colorOverride (+25 more)

### Community 6 - "Home And Projects"
Cohesion: 0.08
Nodes (29): ../../components/project_menu.dart, ../../components/project_tile.dart, ../../core/catalogue/catalogue_repository.dart, core/env/app_env.dart, ../../core/widgets/rename_project_dialog.dart, ../../data/models/project.dart, home_format.dart, day (+21 more)

### Community 7 - "Onboarding And Locale"
Cohesion: 0.08
Nodes (30): catalogueProvider, ../../components/empty_state.dart, ConsumerState, ConsumerStatefulWidget, ../../data/repositories/project_repository.dart, envProvider, event_promo.dart, onboardingDoneProvider (+22 more)

### Community 8 - "Editor Page Wiring"
Cohesion: 0.07
Nodes (27): AppEnv, bool?, ../../l10n/strings.dart, c, showRenameProjectDialog, catalogue, dressed, env (+19 more)

### Community 9 - "Photo Rendering Widgets"
Cohesion: 0.08
Nodes (30): export/export_sheet_body.dart, FilteredPhoto, _FilteredPhotoState, SkinBackground, _SkinBackgroundState, StickerLayer, _StickerLayerState, BoothScreen (+22 more)

### Community 10 - "Environment Config"
Cohesion: 0.09
Nodes (29): build, catalogueProvider, code, contains, env, envProvider, exportFormatProvider, exportSizeProvider (+21 more)

### Community 11 - "Catalogue Repository"
Cohesion: 0.07
Nodes (28): @visibleForTesting, activeEvent, aliases, bingkaiSkins, bundled, _bundledJson, byId, catalogBaseOf (+20 more)

### Community 12 - "Design Tokens"
Cohesion: 0.07
Nodes (27): int get, bumpExportCount, exportCount, exportFormat, exportSize, _kExportFormat, _kExports, _kExportSize (+19 more)

### Community 13 - "Photo Capture And Export"
Cohesion: 0.07
Nodes (26): BoothPhotoCapture, ../capture/booth_capture.dart, ../../core/image/photo_import.dart, editor_export.dart, _addFromBooth, _addFromGallery, _booth, _boundary (+18 more)

### Community 14 - "App Routes And Screens"
Cohesion: 0.09
Nodes (24): ConsumerWidget, core/router/app_router.dart, core/theme/app_theme.dart, data/providers/app_providers.dart, ../../features/capture/booth_screen.dart, ../../features/editor/editor_page.dart, ../../features/editor/template_picker_screen.dart, ../../features/home/home_screen.dart (+16 more)

### Community 15 - "Linux Flutter Embedding"
Cohesion: 0.09
Nodes (22): FlPluginRegistry, FlView, GApplication, gboolean, gchar, GObject, GtkApplication, fl_register_plugins() (+14 more)

### Community 16 - "App Bootstrap"
Cohesion: 0.09
Nodes (22): app.dart, data/services/preferences_service.dart, AppEnv, catalogUrl, debugOverlay, fromDotEnv, sentryDsn, sentryTracesRate (+14 more)

### Community 17 - "Skin Panel Painting"
Cohesion: 0.08
Nodes (24): caption_geometry.dart, caption_pill.dart, ../../core/render/skin_painter.dart, ../../core/render/sticker_layer.dart, adjusts, backgroundOverride, build, captionColor (+16 more)

### Community 18 - "LUT Filter Shader"
Cohesion: 0.08
Nodes (24): FragmentProgram?, FragmentShader, Future, ../image/photo_cache.dart, ../image/photo_source.dart, adjust, _build, _bundled (+16 more)

### Community 19 - "Project Tile Menu"
Cohesion: 0.09
Nodes (21): ../../core/theme/app_tokens.dart, build, onMenu, onOpen, preview, ProjectTile, subtitle, title (+13 more)

### Community 20 - "Settings And Preferences"
Cohesion: 0.12
Nodes (22): exportFormatProvider, exportSizeProvider, _export, current, options, pickExportFormat, pickExportSize, pickThemeMode (+14 more)

### Community 21 - "Booth Capture Flow"
Cohesion: 0.09
Nodes (22): booth/booth_body.dart, booth/booth_camera.dart, booth/booth_capture_flow.dart, booth/booth_review_flow.dart, camera_permission_view.dart, build, _controller, _count (+14 more)

### Community 22 - "Photo Panel Actions"
Cohesion: 0.09
Nodes (21): foto/foto_entry_view.dart, foto/foto_tool_bar.dart, int?, build, canRemove, FotoEntryView, onBooth, onGallery (+13 more)

### Community 23 - "Design Tokens"
Cohesion: 0.09
Nodes (21): bool get, double x, y, w,, _authored, AuthoredSlotPlacement, _bandMapped, BandMappedSlotPlacement, cornerRadius, h (+13 more)

### Community 24 - "Template Canvas"
Cohesion: 0.09
Nodes (21): canvas/slot_content.dart, canvas/template_canvas_view.dart, adjusts, backgroundOverride, build, captionColor, captionText, catalogBase (+13 more)

### Community 25 - "Skin Picker Panel"
Cohesion: 0.11
Nodes (19): common/panel_badges.dart, common/panel_tile_bg.dart, common/skin_thumb_mini.dart, panelTileBg, active, build, LayoutTile, onTap (+11 more)

### Community 26 - "Sticker Decor Placement"
Cohesion: 0.10
Nodes (20): decor_size.dart, asset, ax, ay, bandName, color, DecorPlacement, dieCut (+12 more)

### Community 27 - "Photo Capture And Export"
Cohesion: 0.11
Nodes (18): ../../core/catalogue/models.dart, layout/layout_tile.dart, activeId, build, LayoutPanel, templates, build, catalogBase (+10 more)

### Community 28 - "Filter Picker Panel"
Cohesion: 0.12
Nodes (18): ../../core/filter/lut_filter.dart, ../../core/render/photo_adjust.dart, filter_tile.dart, activeId, build, crop, filters, FilterStrip (+10 more)

### Community 29 - "Community 63"
Cohesion: 0.11
Nodes (18): ../../data/models/export_preset.dart, export_option_cards.dart, export_size_grid.dart, build, canvasLongest, empty, ExportSheetBody, format (+10 more)

### Community 30 - "Community 22"
Cohesion: 0.10
Nodes (19): GestureScaleEndCallback?, GestureScaleStartCallback?, GestureScaleUpdateCallback?, SlotGeometry, build, child, filled, geometry (+11 more)

### Community 31 - "Photo Grading Model"
Cohesion: 0.11
Nodes (18): brightness, contrast, copyWith, dx, dy, grain, intensity, key (+10 more)

### Community 32 - "Strip Thumbnails"
Cohesion: 0.11
Nodes (17): AssetImageLoader?, ../../core/image/image_loader.dart, double get, build, catalogBase, height, loader, mode (+9 more)

### Community 33 - "Sticker Layer Assets"
Cohesion: 0.11
Nodes (17): ../image/image_loader.dart, _assets, build, catalogBase, createState, _defaults, didUpdateWidget, initState (+9 more)

### Community 34 - "Image Loading Cache"
Cohesion: 0.11
Nodes (17): backgroundOverride, build, _bundled, createState, didUpdateWidget, initState, layout, _load (+9 more)

### Community 35 - "Community 29"
Cohesion: 0.11
Nodes (17): bands, cap, cx, cy, designH, designW, dxx, dyy (+9 more)

### Community 36 - "Template Layer Overlays"
Cohesion: 0.11
Nodes (17): build, catalogBase, createState, _defaults, didUpdateWidget, images, _imgs, initState (+9 more)

### Community 37 - "Community 32"
Cohesion: 0.12
Nodes (16): BorderRadius, double?, border, fillColor, frameColor, frameWidth, newEngine, plusColor (+8 more)

### Community 38 - "Project Card Menu"
Cohesion: 0.12
Nodes (15): IconData, build, danger, icon, item, label, ProjectMenuItem, _ProjectMenuRow (+7 more)

### Community 39 - "Community 37"
Cohesion: 0.12
Nodes (16): AdjustTool, adjustTools, _brightness, _contrast, _grain, icon, labelKey, _saturation (+8 more)

### Community 40 - "Adjust Panel"
Cohesion: 0.12
Nodes (14): adjust/adjust_tool_strip.dart, adjust/adjust_tools.dart, common/select_hint.dart, common/slider_action_row.dart, adjust, build, createState, hasSelection (+6 more)

### Community 41 - "Community 38"
Cohesion: 0.12
Nodes (15): booth_preview.dart, booth_rail.dart, booth_shutter.dart, BoothBody, build, controller, count, flash (+7 more)

### Community 42 - "Skin Picker Panel"
Cohesion: 0.12
Nodes (15): common/caption_swatch_preview.dart, common/color_section_row.dart, activeSkinId, bgOptions, bgSelected, build, captionPreview, captionPreviewColor (+7 more)

### Community 43 - "Template Canvas"
Cohesion: 0.12
Nodes (15): acc, base, buildPhotoContent, content, cropOf, _crops, end, factor (+7 more)

### Community 44 - "Photo Cache Store"
Cohesion: 0.13
Nodes (14): image_loader.dart, _blank, clear, coverCrop, _crop, _full, _lut, maxCropEntries (+6 more)

### Community 45 - "Catalogue Repository"
Cohesion: 0.15
Nodes (14): AssetImageLoader, bundled, BundledImageLoader, _cachedFile, catalogBase, CatalogueImageLoader, clear, codec (+6 more)

### Community 46 - "Caption Panel"
Cohesion: 0.14
Nodes (12): common/toggle_row.dart, build, CaptionPanel, controller, onTextChanged, show, useDate, build (+4 more)

### Community 47 - "Community 48"
Cohesion: 0.14
Nodes (13): build, busy, canUndo, EditorAppBar, onBack, onExport, onRename, onUndo (+5 more)

### Community 48 - "Community 92"
Cohesion: 0.15
Nodes (11): adjust_tools.dart, active, AdjustToolStrip, build, onPick, build, CategoryChips, labels (+3 more)

### Community 49 - "Photo Capture And Export"
Cohesion: 0.15
Nodes (11): basic_rows.dart, build, SettingsAboutGroup, build, children, SettingsGroup, title, package:in_app_review/in_app_review.dart (+3 more)

### Community 50 - "Photo Capture And Export"
Cohesion: 0.15
Nodes (12): ../../core/export/strip_exporter.dart, export_sheet.dart, choice, exportEditor, layout, longest, preset, setExportFormat (+4 more)

### Community 51 - "Sticker Scene"
Cohesion: 0.15
Nodes (12): decor_layout.dart, die_cut_sticker.dart, image_sticker.dart, assets, build, _decor, layout, scale (+4 more)

### Community 52 - "Booth Capture Flow"
Cohesion: 0.15
Nodes (12): FlashMode, BoothRail, BoothRailButton, build, flash, framesLeft, icon, label (+4 more)

### Community 53 - "Sticker Model"
Cohesion: 0.15
Nodes (12): asset, BandScale, color, designH, dxx, dyy, fromSkin, PlacedSticker (+4 more)

### Community 54 - "Settings And Preferences"
Cohesion: 0.15
Nodes (12): appVersionLabel, clearTempCache, _dirBytes, openExternalUrl, settingsPrivacyUrl, settingsStoreUrl, settingsTermsUrl, storageUsedLabel (+4 more)

### Community 55 - "Windows Native Runner"
Cohesion: 0.24
Nodes (9): _In_, _In_opt_, vector, wWinMain(), string, wchar_t, CreateAndAttachConsole(), GetCommandLineArguments() (+1 more)

### Community 56 - "Sticker Placement"
Cohesion: 0.17
Nodes (11): count, density, max, maxSize, minSize, out, placeStickers, rnd (+3 more)

### Community 57 - "Booth Capture Flow"
Cohesion: 0.18
Nodes (9): booth_review_screen.dart, Duration, openBoothReview, showCaptureFailed, use, gap, out, runBoothCapture (+1 more)

### Community 58 - "Editor State Base"
Cohesion: 0.18
Nodes (10): ChangeNotifier, ../../core/image/photo_source.dart, GlobalKey, EditorController, boundaryKey, build, catalogBase, controller (+2 more)

### Community 59 - "Community 62"
Cohesion: 0.18
Nodes (10): EdgeInsetsGeometry, actions, build, leading, max, min, onChanged, padding (+2 more)

### Community 60 - "Filter Picker Panel"
Cohesion: 0.18
Nodes (10): filter/filter_strip.dart, activeId, build, crop, FilterPanel, filters, hasSelection, intensity (+2 more)

### Community 61 - "Photo Capture And Export"
Cohesion: 0.20
Nodes (11): _, edgeFor, ExportPreset, full, id, jpg, longEdge, medsos (+3 more)

### Community 62 - "Theme And Dialogs"
Cohesion: 0.20
Nodes (8): build, NewStarBadge, ProBadge, build, ProBadge, build, EmptyIllustration, StatelessWidget

### Community 63 - "Web App Manifest"
Cohesion: 0.18
Nodes (10): background_color, description, display, icons, name, orientation, prefer_related_applications, short_name (+2 more)

### Community 64 - "Photo Import Pipeline"
Cohesion: 0.27
Nodes (8): ../../core/image/photo_capture.dart, dart:io, capture, GalleryPhotoCapture, PhotoCapture, BoothPhotoCapture, capture, photo_import.dart

### Community 65 - "Community 71"
Cohesion: 0.20
Nodes (9): foto_tool_button.dart, build, FotoToolBar, onCrop, onMirror, onRemove, onReplace, onReset (+1 more)

### Community 66 - "Template Picker"
Cohesion: 0.20
Nodes (9): FilterDef, SkinDef, build, catalogBase, filter, ProjectPreview, ProjectPreviewMissing, skin (+1 more)

### Community 67 - "Template Picker"
Cohesion: 0.20
Nodes (9): build, captionColor, captionText, catalogBase, h, layout, skin, SkinThumbMini (+1 more)

### Community 68 - "Community 76"
Cohesion: 0.20
Nodes (9): activeSkinId, build, captionPreview, captionPreviewColor, catalogBase, layout, SkinCarousel, skins (+1 more)

### Community 69 - "Template Picker"
Cohesion: 0.20
Nodes (9): build, catalogBase, dressed, filter, PickerPreview, skin, template, width (+1 more)

### Community 70 - "Community 77"
Cohesion: 0.20
Nodes (9): build, icon, onTap, SettingsNavRow, SettingsValueRow, subtitle, subtitleBold, title (+1 more)

### Community 71 - "Agent Working Agreement"
Cohesion: 0.22
Nodes (8): AGENTS.md — Jembooth, Don't, Konvensi wajib, Perintah, Peta arsitektur, Reusability contract (wajib untuk komponen baru/ubah), Router gate (`lib/core/router/app_router.dart`), State (Riverpod 3, tanpa StateProvider)

### Community 72 - "Project Tile Menu"
Cohesion: 0.22
Nodes (7): BoothShutter, build, onTap, build, CameraPermissionView, onRetry, VoidCallback

### Community 73 - "Photo Capture And Export"
Cohesion: 0.22
Nodes (9): build, initState, _pickLayout, _pickSkin, _rename, build, _confirmDelete, projectsProvider (+1 more)

### Community 74 - "Custom Painters"
Cohesion: 0.25
Nodes (8): CustomPainter, _LutPainter, SkinPainter, SilhouettePainter, ShapePainter, _DressedPainter, _SchematicPainter, _LayersPainter

### Community 75 - "Design System Doc"
Cohesion: 0.25
Nodes (7): Aturan tambah komponen baru, Canvas / strip (bukan Material standar), DESIGN_SYSTEM.md — Jembooth, Foto / filter, Komponen standar, Token angka (`AppTokens`), Warna

### Community 76 - "Sticker Painting"
Cohesion: 0.25
Nodes (7): Image, build, image, ImagePainter, ImageSticker, paint, shouldRepaint

### Community 77 - "Project Tile Menu"
Cohesion: 0.25
Nodes (7): actionLabel, build, EmptyState, illustration, onAction, subtitle, title

### Community 78 - "Sticker Painting"
Cohesion: 0.25
Nodes (7): build, child, color, DieCutSticker, image, paint, shouldRepaint

### Community 79 - "Sticker Painting"
Cohesion: 0.25
Nodes (7): build, color, paint, shape, ShapeSticker, shouldRepaint, shape_paths.dart

### Community 80 - "Community 88"
Cohesion: 0.25
Nodes (7): BoothCameraStart, controller, denied, lenses, nextFlashMode, order, startBoothCamera

### Community 81 - "Shared Panel Widgets"
Cohesion: 0.25
Nodes (7): build, ExportFormatCard, ExportSizeCard, onTap, selected, sub, title

### Community 82 - "Project Tile Menu"
Cohesion: 0.25
Nodes (7): build, colors, ColorSectionRow, selected, title, trailing, Widget

### Community 83 - "Community 77"
Cohesion: 0.25
Nodes (7): build, onTap, selected, SettingsOptionRow, subtitle, title, String?

### Community 84 - "Community 90"
Cohesion: 0.25
Nodes (7): build, color, paint, PlusMark, _PlusPainter, shouldRepaint, size

### Community 85 - "Sticker Decor Placement"
Cohesion: 0.29
Nodes (6): dart:math, authoredW, ay, hh, responsiveDecorSize, ww

### Community 86 - "Photo Source Model"
Cohesion: 0.29
Nodes (6): ImageProvider, file, image, key, memory, PhotoSource

### Community 87 - "Photo Import Pipeline"
Cohesion: 0.29
Nodes (6): cropToAspect, files, importFromGallery, out, package:image_cropper/image_cropper.dart, package:image_picker/image_picker.dart

### Community 88 - "Sticker Layer"
Cohesion: 0.29
Nodes (6): drawHeart, drawSparkle, drawStar, h, path, w

### Community 89 - "Sticker Assets"
Cohesion: 0.33
Nodes (5): ../catalogue/models.dart, decor, items, resolveStickerAssets, stickers

### Community 90 - "Skin Picker Panel"
Cohesion: 0.33
Nodes (5): Color, build, CaptionSwatchPreview, color, text

### Community 91 - "Sticker Painting"
Cohesion: 0.33
Nodes (5): dart:typed_data, dart:ui, capture, StripExporter, package:flutter/rendering.dart

### Community 92 - "Reuse Audit Doc"
Cohesion: 0.33
Nodes (5): Data / service, REUSE_AUDIT.md — Jembooth, Screen (dominan tidak reusable — wajar, tapi harus tipis), Urutan Fase B (selesai semua), Widget / render

### Community 93 - "Localization Strings"
Cohesion: 0.33
Nodes (5): editor_controller.dart, EditorTool, build, tool, ToolRail

### Community 94 - "Desktop CMake Builds"
Cohesion: 0.47
Nodes (6): Linux project-level CMake build configuration, Linux Flutter library CMake build steps, Linux runner executable CMake target, Windows project-level CMake build configuration, Windows Flutter library CMake build steps, Windows runner executable CMake target

### Community 95 - "Community 104"
Cohesion: 0.47
Nodes (5): find_file(), main(), Verify thanksgiving audit coverage for both apps. Usage: python3…, True when maroon thanksgiving bg covers a good chunk of canvas., skin_ok()

### Community 96 - "Booth Capture Flow"
Cohesion: 0.40
Nodes (4): booth_session.dart, runBoothCapture, runBoothFlow, package:camera/camera.dart

### Community 97 - "Booth Capture Flow"
Cohesion: 0.40
Nodes (4): CameraController, BoothPreview, build, controller

### Community 98 - "Community 105"
Cohesion: 0.60
Nodes (4): audit(), main(), Definitive coverage check with explicit filename->layout mapping., skin_ok()

### Community 99 - "Shared Abstractions"
Cohesion: 0.40
Nodes (5): Catalogue and loadCatalogue provider, ImageLoader abstraction (AssetImageLoader, CatalogueImageLoader, BundledImageLoader), ProjectsNotifier and ProjectStore, TemplateLayers widget, shared_preferences dependency

### Community 100 - "Canvas Render Pipeline"
Cohesion: 0.40
Nodes (5): PhotoSource and PhotoImageCache, StickerLayer, StripExporter, StripThumb and MiniStripThumb merge, TemplateCanvas

### Community 101 - "Photo Import Pipeline"
Cohesion: 0.40
Nodes (4): BoothReviewScreen, build, files, List

### Community 102 - "Catalogue Repository"
Cohesion: 0.50
Nodes (3): pickerCategoryKeys, pickerChipOrder, Map

## Knowledge Gaps
- **1001 isolated node(s):** `flutter_controller_`, `project_`, `child_content_`, `quit_on_close_`, `window_handle_` (+996 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **17 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `LayoutTemplate` connect `Dart Package Imports` to `Editor Controller State`, `Catalogue Data Models`, `Home And Projects`, `Editor Page Wiring`, `Catalogue Repository`, `Photo Capture And Export`, `App Routes And Screens`, `Skin Panel Painting`, `LUT Filter Shader`, `Project Tile Menu`, `Design Tokens`, `Template Canvas`, `Skin Picker Panel`, `Sticker Decor Placement`, `Photo Capture And Export`, `Filter Picker Panel`, `Photo Grading Model`, `Strip Thumbnails`, `Sticker Layer Assets`, `Image Loading Cache`, `Community 29`, `Template Layer Overlays`, `Community 32`, `Skin Picker Panel`, `Template Canvas`, `Sticker Scene`, `Sticker Model`, `Sticker Placement`, `Filter Picker Panel`, `Template Picker`, `Template Picker`, `Community 76`, `Template Picker`, `Sticker Assets`?**
  _High betweenness centrality (0.068) - this node is a cross-community bridge._
- **Why does `ProjectsNotifier` connect `Project Data Model` to `Photo Import Pipeline`, `Home And Projects`, `Onboarding And Locale`, `Editor Page Wiring`, `Environment Config`, `Photo Capture And Export`?**
  _High betweenness centrality (0.007) - this node is a cross-community bridge._
- **Why does `SkinDef` connect `Template Picker` to `Sticker Layer Assets`, `Image Loading Cache`, `Editor Controller State`, `Template Picker`, `Template Picker`, `Catalogue Data Models`, `Editor Page Wiring`, `Skin Panel Painting`, `Sticker Scene`, `Design Tokens`, `Template Canvas`, `Skin Picker Panel`, `Photo Grading Model`?**
  _High betweenness centrality (0.007) - this node is a cross-community bridge._
- **What connects `flutter_controller_`, `project_`, `child_content_` to the rest of the system?**
  _1001 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Windows Plugin Registration` be split into smaller, more focused modules?**
  _Cohesion score 0.0597567424643046 - nodes in this community are weakly interconnected._
- **Should `Editor Controller State` be split into smaller, more focused modules?**
  _Cohesion score 0.03571428571428571 - nodes in this community are weakly interconnected._
- **Should `macOS Flutter Embedding` be split into smaller, more focused modules?**
  _Cohesion score 0.04846938775510204 - nodes in this community are weakly interconnected._