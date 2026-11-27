# Graph Report - jembooth  (2026-11-28)

## Corpus Check
- cluster-only mode — file stats not available

## Summary
- 1078 nodes · 1497 edges · 67 communities (63 shown, 4 thin omitted)
- Extraction: 99% EXTRACTED · 1% INFERRED · 0% AMBIGUOUS · INFERRED: 22 edges (avg confidence: 0.8)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `face8cb1`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Win32Window
- models.dart
- GeneratedPluginRegistrant.swift
- editor_page.dart
- State
- catalogue_repository.dart
- my_application.cc
- preferences_service.dart
- skin_panel.dart
- app_env.dart
- editor_controller.dart
- wWinMain
- manifest.json
- jembooth Flutter package manifest
- main.dart
- EditorController
- language_screen.dart
- photo_source.dart
- Linux project-level CMake build configuration
- template_layers.dart
- MainActivity.kt
- String?
- booth_screen.dart
- template_canvas.dart
- StatelessWidget
- editor_controller_test.dart
- lut_filter.dart
- sticker_layer.dart
- dart:io
- skin_painter.dart
- home_screen.dart
- project.dart
- photo_adjust.dart
- settings_screen.dart
- package:flutter/material.dart
- projectsProvider
- photo_cache.dart
- project_repository.dart
- template_picker_screen.dart
- app_providers.dart
- ../../core/catalogue/models.dart
- project_store.dart
- caption_panel.dart
- app_router.dart
- localeCodeProvider
- welcome_screen.dart
- _
- adjust_panel.dart
- AGENTS.md — Jembooth
- project_tile.dart
- foto_panel.dart
- empty_state.dart
- event_promo.dart
- DESIGN_SYSTEM.md — Jembooth
- strings.dart
- app_smoke_test.dart
- export_sheet.dart
- _EditorPageState
- REUSE_AUDIT.md — Jembooth
- static const
- TemplateCanvas
- Rect
- dart:ui

## God Nodes (most connected - your core abstractions)
1. `Win32Window` - 22 edges
2. `_` - 13 edges
3. `MessageHandler` - 12 edges
4. `projectsProvider` - 11 edges
5. `LayoutTemplate` - 11 edges
6. `FlutterWindow` - 10 edges
7. `Create` - 10 edges
8. `WndProc` - 10 edges
9. `MessageHandler` - 9 edges
10. `SkinDef` - 8 edges

## Surprising Connections (you probably didn't know these)
- `iOS launch screen customizable assets` --conceptually_related_to--> `Flutter web index HTML shell`  [INFERRED]
  ios/Runner/Assets.xcassets/LaunchImage.imageset/README.md → web/index.html
- `Bundled brand LUT template and env assets` --shares_data_with--> `Flutter web index HTML shell`  [INFERRED]
  pubspec.yaml → web/index.html
- `Flutter app plugin dependencies` --conceptually_related_to--> `Linux project-level CMake build configuration`  [INFERRED]
  pubspec.yaml → linux/CMakeLists.txt
- `Flutter app plugin dependencies` --conceptually_related_to--> `Windows project-level CMake build configuration`  [INFERRED]
  pubspec.yaml → windows/CMakeLists.txt
- `Win32Window::Win32Window()` --calls--> `Destroy`  [INFERRED]
  windows/runner/win32_window.cpp → windows/runner/win32_window.h

## Import Cycles
- None detected.

## Communities (67 total, 4 thin omitted)

### Community 0 - "Win32Window"
Cohesion: 0.06
Nodes (53): PluginRegistry, Point, Size, unique_ptr, RegisterPlugins(), DartProject, HWND, LPARAM (+45 more)

### Community 1 - "models.dart"
Cohesion: 0.04
Nodes (45): Color? get, DateTime start,, double canvasW,, double x, y, w,, accent, activeAt, align, background (+37 more)

### Community 2 - "GeneratedPluginRegistrant.swift"
Cohesion: 0.05
Nodes (35): Any, Cocoa, file_selector_macos, Flutter, FlutterAppDelegate, FlutterImplicitEngineBridge, FlutterImplicitEngineDelegate, FlutterMacOS (+27 more)

### Community 3 - "editor_page.dart"
Cohesion: 0.07
Nodes (29): ../capture/booth_capture.dart, ../../core/export/strip_exporter.dart, ../../data/models/export_preset.dart, export_sheet.dart, _addFromBooth, _addFromGallery, _booth, _boundary (+21 more)

### Community 4 - "State"
Cohesion: 0.27
Nodes (10): FilteredPhoto, _FilteredPhotoState, SkinBackground, _SkinBackgroundState, StickerLayer, _StickerLayerState, TemplateCanvas, _TemplateCanvasState (+2 more)

### Community 5 - "catalogue_repository.dart"
Cohesion: 0.06
Nodes (36): activeEvent, aliases, bundled, _bundledJson, catalogBaseOf, Catalogue, categories, events (+28 more)

### Community 6 - "my_application.cc"
Cohesion: 0.09
Nodes (22): FlPluginRegistry, FlView, GApplication, gboolean, gchar, GObject, GtkApplication, fl_register_plugins() (+14 more)

### Community 7 - "preferences_service.dart"
Cohesion: 0.07
Nodes (26): bool get, int? get, bumpExportCount, exportCount, exportFormat, exportSize, _kExportFormat, _kExports (+18 more)

### Community 8 - "skin_panel.dart"
Cohesion: 0.14
Nodes (13): Color?, LayoutTemplate, activeSkinId, bgOptions, bgSelected, build, captionPreview, captionPreviewColor (+5 more)

### Community 9 - "app_env.dart"
Cohesion: 0.25
Nodes (7): AppEnv, catalogUrl, debugOverlay, fromDotEnv, sentryDsn, sentryTracesRate, package:flutter_dotenv/flutter_dotenv.dart

### Community 10 - "editor_controller.dart"
Cohesion: 0.04
Nodes (47): EditorTool get, FilterDef get, LayoutTemplate get, _adjust, backgroundOverride, _bgOverride, bgPalette, bgSelected (+39 more)

### Community 11 - "wWinMain"
Cohesion: 0.24
Nodes (9): _In_, _In_opt_, vector, wWinMain(), string, wchar_t, CreateAndAttachConsole(), GetCommandLineArguments() (+1 more)

### Community 12 - "manifest.json"
Cohesion: 0.18
Nodes (10): background_color, description, display, icons, name, orientation, prefer_related_applications, short_name (+2 more)

### Community 13 - "jembooth Flutter package manifest"
Cohesion: 0.25
Nodes (8): Dart analyzer and linter configuration, iOS launch screen customizable assets, Bundled brand LUT template and env assets, flutter_lints recommended lint set, jembooth Flutter package manifest, Flutter online documentation and learning resources, jembooth README Flutter starter project, Flutter web index HTML shell

### Community 14 - "main.dart"
Cohesion: 0.20
Nodes (9): app.dart, core/env/app_env.dart, data/services/preferences_service.dart, env, main, prefs, _run, svc (+1 more)

### Community 16 - "language_screen.dart"
Cohesion: 0.16
Nodes (12): core/router/app_router.dart, core/theme/app_theme.dart, data/providers/app_providers.dart, rawLocaleProvider, build, createState, _pick, _row (+4 more)

### Community 17 - "photo_source.dart"
Cohesion: 0.25
Nodes (7): dart:typed_data, ImageProvider, file, image, key, memory, PhotoSource

### Community 18 - "Linux project-level CMake build configuration"
Cohesion: 0.43
Nodes (7): Linux project-level CMake build configuration, Linux Flutter library CMake build steps, Linux runner executable CMake target, Flutter app plugin dependencies, Windows project-level CMake build configuration, Windows Flutter library CMake build steps, Windows runner executable CMake target

### Community 19 - "template_layers.dart"
Cohesion: 0.05
Nodes (44): ../../core/image/image_loader.dart, CustomPainter, double get, _LutPainter, SkinPainter, _ImagePainter, _ShapePainter, build (+36 more)

### Community 26 - "booth_screen.dart"
Cohesion: 0.05
Nodes (40): booth_review_screen.dart, booth_session.dart, camera_permission_view.dart, CameraController?, FlashMode, IconData, build, danger (+32 more)

### Community 27 - "template_canvas.dart"
Cohesion: 0.07
Nodes (29): ../../core/filter/lut_filter.dart, ../../core/image/photo_source.dart, ../../core/render/sticker_layer.dart, acc, adjust, backgroundOverride, base, build (+21 more)

### Community 28 - "StatelessWidget"
Cohesion: 0.08
Nodes (28): ../../core/render/skin_painter.dart, _AssetSticker, _ShapeSticker, _PreviewFill, _Rail, _RailButton, _Shutter, build (+20 more)

### Community 29 - "editor_controller_test.dart"
Cohesion: 0.09
Nodes (21): dart:convert, package:boothforyou/core/catalogue/catalogue_repository.dart, package:boothforyou/core/catalogue/models.dart, package:boothforyou/data/models/export_preset.dart, package:boothforyou/data/models/project.dart, package:boothforyou/data/repositories/project_store.dart, package:boothforyou/features/editor/editor_controller.dart, package:boothforyou/widgets/template_canvas.dart (+13 more)

### Community 30 - "lut_filter.dart"
Cohesion: 0.08
Nodes (25): FragmentProgram?, FragmentShader, Future, ../image/photo_cache.dart, ../image/photo_source.dart, FilterDef, adjust, _build (+17 more)

### Community 31 - "sticker_layer.dart"
Cohesion: 0.08
Nodes (24): asset, _assets, build, _bundled, color, createState, didUpdateWidget, _heart (+16 more)

### Community 32 - "dart:io"
Cohesion: 0.24
Nodes (8): ../../core/image/photo_capture.dart, dart:io, capture, GalleryPhotoCapture, PhotoCapture, BoothPhotoCapture, capture, photo_import.dart

### Community 33 - "skin_painter.dart"
Cohesion: 0.10
Nodes (20): ../catalogue/models.dart, dart:math, ../image/image_loader.dart, backgroundOverride, build, _bundled, createState, didUpdateWidget (+12 more)

### Community 34 - "home_screen.dart"
Cohesion: 0.11
Nodes (18): ../../components/empty_state.dart, ../../components/project_menu.dart, ../../components/project_tile.dart, ../../core/widgets/rename_project_dialog.dart, ../../data/models/project.dart, event_promo.dart, catalogue, day (+10 more)

### Community 35 - "project.dart"
Cohesion: 0.11
Nodes (18): DateTime, copyWithSkin, copyWithTemplate, create, createdAt, duplicated, filterId, fromJson (+10 more)

### Community 36 - "photo_adjust.dart"
Cohesion: 0.11
Nodes (18): SkinDef, brightness, contrast, copyWith, dx, dy, grain, intensity (+10 more)

### Community 37 - "settings_screen.dart"
Cohesion: 0.10
Nodes (19): children, _clearCache, _dirBytes, onTap, _open, _pickFormat, _pickTheme, _privacyUrl (+11 more)

### Community 38 - "package:flutter/material.dart"
Cohesion: 0.12
Nodes (14): ../editor_controller.dart, ../../l10n/strings.dart, buildAppTheme, scheme, c, showRenameProjectDialog, BoothReviewScreen, build (+6 more)

### Community 39 - "projectsProvider"
Cohesion: 0.18
Nodes (16): ConsumerWidget, catalogueProvider, envProvider, projectsProvider, build, _pickSkin, build, _Card (+8 more)

### Community 40 - "photo_cache.dart"
Cohesion: 0.12
Nodes (15): Image, image_loader.dart, _blank, clear, coverCrop, _crop, _full, _lut (+7 more)

### Community 41 - "project_repository.dart"
Cohesion: 0.13
Nodes (15): build, byId, create, duplicate, _patch, ProjectsNotifier, remove, rename (+7 more)

### Community 42 - "template_picker_screen.dart"
Cohesion: 0.12
Nodes (16): class, ../../data/repositories/project_repository.dart, catalogue, _category, _categoryKeys, _chips, createState, dressed (+8 more)

### Community 43 - "app_providers.dart"
Cohesion: 0.14
Nodes (14): build, code, contains, env, _initial, languageChosenProvider, loadCatalogue, resolveLocale (+6 more)

### Community 44 - "../../core/catalogue/models.dart"
Cohesion: 0.15
Nodes (12): ../../core/catalogue/models.dart, activeId, build, FilterPanel, filters, hasSelection, activeId, build (+4 more)

### Community 45 - "project_store.dart"
Cohesion: 0.18
Nodes (12): Project, key, load, MemoryProjectStore, ProjectStore, _rows, save, SharedPrefsProjectStore (+4 more)

### Community 46 - "caption_panel.dart"
Cohesion: 0.15
Nodes (11): build, CameraPermissionView, onRetry, build, CaptionPanel, controller, onTextChanged, show (+3 more)

### Community 47 - "app_router.dart"
Cohesion: 0.17
Nodes (11): ../../core/catalogue/catalogue_repository.dart, ../../features/capture/booth_screen.dart, ../../features/editor/editor_page.dart, ../../features/editor/template_picker_screen.dart, ../../features/home/home_screen.dart, ../../features/onboarding/language_screen.dart, ../../features/onboarding/welcome_screen.dart, ../../features/settings/settings_screen.dart (+3 more)

### Community 48 - "localeCodeProvider"
Cohesion: 0.29
Nodes (11): BoothForYouApp, build, routerProvider, exportFormatProvider, exportSizeProvider, localeCodeProvider, themeModeProvider, build (+3 more)

### Community 49 - "welcome_screen.dart"
Cohesion: 0.16
Nodes (17): ConsumerState, ConsumerStatefulWidget, onboardingDoneProvider, prefsServiceProvider, EditorPage, _EditorPageState, _export, LanguageScreen (+9 more)

### Community 50 - "_"
Cohesion: 0.20
Nodes (11): _, edgeFor, ExportPreset, full, id, jpg, longEdge, medsos (+3 more)

### Community 51 - "adjust_panel.dart"
Cohesion: 0.20
Nodes (9): ../../core/render/photo_adjust.dart, PhotoAdjust, adjust, AdjustPanel, build, hasSelection, label, _SliderRow (+1 more)

### Community 52 - "AGENTS.md — Jembooth"
Cohesion: 0.22
Nodes (8): AGENTS.md — Jembooth, Don't, Konvensi wajib, Perintah, Peta arsitektur, Reusability contract (wajib untuk komponen baru/ubah), Router gate (`lib/core/router/app_router.dart`), State (Riverpod 3, tanpa StateProvider)

### Community 53 - "project_tile.dart"
Cohesion: 0.22
Nodes (8): ../../core/theme/app_tokens.dart, build, onMenu, onOpen, preview, ProjectTile, subtitle, title

### Community 54 - "foto_panel.dart"
Cohesion: 0.22
Nodes (8): int?, build, canRemove, FotoPanel, onBooth, onGallery, onRemove, selected

### Community 55 - "empty_state.dart"
Cohesion: 0.22
Nodes (8): actionLabel, build, EmptyState, illustration, onAction, subtitle, title, Widget?

### Community 56 - "event_promo.dart"
Cohesion: 0.22
Nodes (8): BoothEvent, build, event, EventPromoCard, _fallbackThumb, _heroThumb, package:go_router/go_router.dart, Route /new

### Community 57 - "DESIGN_SYSTEM.md — Jembooth"
Cohesion: 0.25
Nodes (7): Aturan tambah komponen baru, Canvas / strip (bukan Material standar), DESIGN_SYSTEM.md — Jembooth, Foto / filter, Komponen standar, Token angka (`AppTokens`), Warna

### Community 58 - "strings.dart"
Cohesion: 0.25
Nodes (7): appLocales, lang, languageNames, m, _strings, tr, package:flutter/widgets.dart

### Community 59 - "app_smoke_test.dart"
Cohesion: 0.25
Nodes (7): package:boothforyou/app.dart, package:boothforyou/core/env/app_env.dart, package:boothforyou/data/providers/app_providers.dart, package:boothforyou/data/services/preferences_service.dart, package:boothforyou/features/onboarding/language_screen.dart, package:shared_preferences/shared_preferences.dart, main

### Community 60 - "export_sheet.dart"
Cohesion: 0.29
Nodes (6): debugOverlay, showExportSheet, showExportSuccessDialog, package:gal/gal.dart, package:printing/printing.dart, package:share_plus/share_plus.dart

### Community 61 - "_EditorPageState"
Cohesion: 0.29
Nodes (6): Duration, gap, out, runBoothCapture, package:camera/camera.dart, return

### Community 62 - "REUSE_AUDIT.md — Jembooth"
Cohesion: 0.33
Nodes (5): Data / service, REUSE_AUDIT.md — Jembooth, Screen (dominan tidak reusable — wajar, tapi harus tipis), Urutan Fase B (selesai semua), Widget / render

### Community 63 - "static const"
Cohesion: 0.40
Nodes (4): AppTokens, pad, radiusCard, static const

### Community 64 - "TemplateCanvas"
Cohesion: 0.29
Nodes (6): _cropToAspect, files, importFromGallery, out, package:image_cropper/image_cropper.dart, package:image_picker/image_picker.dart

### Community 66 - "dart:ui"
Cohesion: 0.40
Nodes (4): dart:ui, capture, StripExporter, package:flutter/rendering.dart

## Knowledge Gaps
- **583 isolated node(s):** `flutter_controller_`, `project_`, `child_content_`, `quit_on_close_`, `window_handle_` (+578 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **4 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `LayoutTemplate` connect `skin_panel.dart` to `models.dart`, `skin_painter.dart`, `editor_page.dart`, `editor_controller.dart`, `template_picker_screen.dart`, `template_layers.dart`, `template_canvas.dart`, `StatelessWidget`, `sticker_layer.dart`?**
  _High betweenness centrality (0.029) - this node is a cross-community bridge._
- **Why does `_` connect `_` to `static const`?**
  _High betweenness centrality (0.016) - this node is a cross-community bridge._
- **Why does `Project` connect `project_store.dart` to `project.dart`?**
  _High betweenness centrality (0.014) - this node is a cross-community bridge._
- **What connects `flutter_controller_`, `project_`, `child_content_` to the rest of the system?**
  _583 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Win32Window` be split into smaller, more focused modules?**
  _Cohesion score 0.0597567424643046 - nodes in this community are weakly interconnected._
- **Should `models.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.043478260869565216 - nodes in this community are weakly interconnected._
- **Should `GeneratedPluginRegistrant.swift` be split into smaller, more focused modules?**
  _Cohesion score 0.04846938775510204 - nodes in this community are weakly interconnected._