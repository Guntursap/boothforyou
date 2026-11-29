# Graph Report - jembooth  (2026-11-29)

## Corpus Check
- 25 files · ~324,890 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 1164 nodes · 1581 edges · 77 communities (61 shown, 16 thin omitted)
- Extraction: 98% EXTRACTED · 2% INFERRED · 0% AMBIGUOUS · INFERRED: 24 edges (avg confidence: 0.8)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- Windows Plugin Registration
- Editor Controller State
- macOS Flutter Embedding
- Design Tokens
- Catalogue Data Models
- Dart Package Imports
- Photo Rendering Widgets
- Photo Capture And Export
- Template Canvas
- Settings And Preferences
- Booth Capture Flow
- Photo Import Pipeline
- Editor Page Wiring
- Linux Flutter Embedding
- Environment Config
- LUT Filter Shader
- Sticker Layer Assets
- Onboarding And Locale
- Image Loading Cache
- Home And Projects
- App Routes And Screens
- Catalogue Repository
- Template Layer Overlays
- Photo Grading Model
- Project Tile Menu
- Project Data Model
- Skin Panel Painting
- Photo Panel Actions
- Strip Thumbnails
- Image Loader Backends
- Projects Repository
- Template Picker
- Photo Cache Store
- Theme And Dialogs
- Shared Panel Widgets
- Skin Picker Panel
- Filter Picker Panel
- Adjust Panel
- Project Persistence
- Windows Native Runner
- Project Card Menu
- Web App Manifest
- Agent Working Agreement
- App Bootstrap
- Empty State Widget
- Caption Panel
- Custom Painters
- Design System Doc
- Localization Strings
- Photo Source Model
- Strip Exporter
- Reuse Audit Doc
- Editor Tool Rail
- Desktop CMake Builds
- Shared Abstractions
- Canvas Render Pipeline
- Camera Permission View
- Android MainActivity
- Editor State Base
- Riverpod Wiring
- Routing Dependency
- iOS Launch Assets
- Flutter Starter Docs
- Lint Configuration
- Stray Class Token
- Reuse Audit Concept
- SkinPainter Concept
- FilterDef Accessor
- Rect Type
- Nullable String Type
- Printing Dependency
- PhotoAdjust Accessor
- Package Manifest Node

## God Nodes (most connected - your core abstractions)
1. `Win32Window` - 22 edges
2. `_` - 13 edges
3. `MessageHandler` - 12 edges
4. `LayoutTemplate` - 11 edges
5. `FlutterWindow` - 10 edges
6. `Create` - 10 edges
7. `WndProc` - 10 edges
8. `MessageHandler` - 9 edges
9. `AGENTS.md — Jembooth` - 8 edges
10. `SkinDef` - 8 edges

## Surprising Connections (you probably didn't know these)
- `iOS launch screen customizable assets` --conceptually_related_to--> `Flutter web index HTML shell`  [INFERRED]
  ios/Runner/Assets.xcassets/LaunchImage.imageset/README.md → web/index.html
- `Win32Window::Win32Window()` --calls--> `Destroy`  [INFERRED]
  windows/runner/win32_window.cpp → windows/runner/win32_window.h
- `wWinMain()` --calls--> `CreateAndAttachConsole()`  [INFERRED]
  windows/runner/main.cpp → windows/runner/utils.cpp
- `Linux project-level CMake build configuration` --conceptually_related_to--> `Windows project-level CMake build configuration`  [EXTRACTED]
  linux/CMakeLists.txt → windows/CMakeLists.txt
- `Linux Flutter library CMake build steps` --conceptually_related_to--> `Windows Flutter library CMake build steps`  [EXTRACTED]
  linux/flutter/CMakeLists.txt → windows/flutter/CMakeLists.txt

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **** — docs_reuse_audit_imageloader, docs_reuse_audit_templatelayers, docs_reuse_audit_skinbackground, docs_reuse_audit_stickerlayer [INFERRED]

## Communities (77 total, 16 thin omitted)

### Community 0 - "Windows Plugin Registration"
Cohesion: 0.06
Nodes (53): PluginRegistry, Point, Size, unique_ptr, RegisterPlugins(), DartProject, HWND, LPARAM (+45 more)

### Community 1 - "Editor Controller State"
Cohesion: 0.04
Nodes (52): EditorTool get, LayoutTemplate get, _adjusts, backgroundOverride, _bgOverride, bgPalette, bgSelected, _busy (+44 more)

### Community 2 - "macOS Flutter Embedding"
Cohesion: 0.05
Nodes (35): Any, Cocoa, file_selector_macos, Flutter, FlutterAppDelegate, FlutterImplicitEngineBridge, FlutterImplicitEngineDelegate, FlutterMacOS (+27 more)

### Community 3 - "Design Tokens"
Cohesion: 0.05
Nodes (43): bool get, int get, AppTokens, pad, radiusCard, _, edgeFor, ExportPreset (+35 more)

### Community 4 - "Catalogue Data Models"
Cohesion: 0.04
Nodes (44): Color get, DateTime start,, double canvasW,, double x, y, w,, accent, activeAt, align, background (+36 more)

### Community 5 - "Dart Package Imports"
Cohesion: 0.06
Nodes (29): dart:convert, package:boothforyou/app.dart, package:boothforyou/core/catalogue/catalogue_repository.dart, package:boothforyou/core/catalogue/models.dart, package:boothforyou/core/env/app_env.dart, package:boothforyou/core/render/photo_adjust.dart, package:boothforyou/data/models/export_preset.dart, package:boothforyou/data/models/project.dart (+21 more)

### Community 6 - "Photo Rendering Widgets"
Cohesion: 0.07
Nodes (33): ../../data/models/export_preset.dart, FilteredPhoto, _FilteredPhotoState, SkinBackground, _SkinBackgroundState, StickerLayer, _StickerLayerState, BoothScreen (+25 more)

### Community 7 - "Photo Capture And Export"
Cohesion: 0.06
Nodes (32): BoothPhotoCapture, ../capture/booth_capture.dart, ../../core/export/strip_exporter.dart, ../../core/image/photo_import.dart, export_sheet.dart, _addFromBooth, _addFromGallery, _booth (+24 more)

### Community 8 - "Template Canvas"
Cohesion: 0.07
Nodes (29): ../../core/render/sticker_layer.dart, acc, adjusts, backgroundOverride, base, build, _caption, captionColor (+21 more)

### Community 9 - "Settings And Preferences"
Cohesion: 0.08
Nodes (29): exportFormatProvider, exportSizeProvider, build, children, _clearCache, _dirBytes, onTap, _open (+21 more)

### Community 10 - "Booth Capture Flow"
Cohesion: 0.07
Nodes (28): booth_review_screen.dart, booth_session.dart, camera_permission_view.dart, CameraController?, FlashMode, build, _controller, _count (+20 more)

### Community 11 - "Photo Import Pipeline"
Cohesion: 0.08
Nodes (23): ../../core/image/photo_capture.dart, dart:io, Duration, capture, GalleryPhotoCapture, PhotoCapture, cropToAspect, files (+15 more)

### Community 12 - "Editor Page Wiring"
Cohesion: 0.11
Nodes (27): catalogueProvider, ConsumerState, ConsumerStatefulWidget, ConsumerWidget, envProvider, build, EditorPage, _EditorPageState (+19 more)

### Community 13 - "Linux Flutter Embedding"
Cohesion: 0.09
Nodes (22): FlPluginRegistry, FlView, GApplication, gboolean, gchar, GObject, GtkApplication, fl_register_plugins() (+14 more)

### Community 14 - "Environment Config"
Cohesion: 0.08
Nodes (25): AppEnv, catalogUrl, debugOverlay, fromDotEnv, sentryDsn, sentryTracesRate, build, catalogueProvider (+17 more)

### Community 15 - "LUT Filter Shader"
Cohesion: 0.08
Nodes (25): FragmentProgram?, FragmentShader, Future, ../image/photo_cache.dart, ../image/photo_source.dart, FilterDef, adjust, _build (+17 more)

### Community 16 - "Sticker Layer Assets"
Cohesion: 0.08
Nodes (25): asset, _assets, build, _bundled, color, createState, didUpdateWidget, _heart (+17 more)

### Community 17 - "Onboarding And Locale"
Cohesion: 0.13
Nodes (21): localeCodeProvider, onboardingDoneProvider, prefsServiceProvider, rawLocaleProvider, build, createState, _LanguageScreenState, _pick (+13 more)

### Community 18 - "Image Loading Cache"
Cohesion: 0.09
Nodes (21): AssetImageLoader?, ../catalogue/models.dart, dart:math, ../image/image_loader.dart, backgroundOverride, build, _bundled, createState (+13 more)

### Community 19 - "Home And Projects"
Cohesion: 0.10
Nodes (20): ../../components/empty_state.dart, ../../components/project_menu.dart, ../../components/project_tile.dart, ../../core/widgets/rename_project_dialog.dart, ../../data/models/project.dart, event_promo.dart, catalogue, createState (+12 more)

### Community 20 - "App Routes And Screens"
Cohesion: 0.11
Nodes (19): ../../core/catalogue/catalogue_repository.dart, core/router/app_router.dart, core/theme/app_theme.dart, data/providers/app_providers.dart, ../../features/capture/booth_screen.dart, ../../features/editor/editor_page.dart, ../../features/editor/template_picker_screen.dart, ../../features/home/home_screen.dart (+11 more)

### Community 21 - "Catalogue Repository"
Cohesion: 0.10
Nodes (20): activeEvent, aliases, bundled, _bundledJson, catalogBaseOf, Catalogue, categories, events (+12 more)

### Community 22 - "Template Layer Overlays"
Cohesion: 0.10
Nodes (20): build, catalogBase, createState, _defaults, didUpdateWidget, images, _imgs, initState (+12 more)

### Community 23 - "Photo Grading Model"
Cohesion: 0.10
Nodes (19): SkinDef, brightness, contrast, copyWith, dx, dy, grain, intensity (+11 more)

### Community 24 - "Project Tile Menu"
Cohesion: 0.11
Nodes (17): ../../core/theme/app_tokens.dart, data/services/preferences_service.dart, build, onMenu, onOpen, preview, ProjectTile, subtitle (+9 more)

### Community 25 - "Project Data Model"
Cohesion: 0.11
Nodes (18): DateTime, copyWithSkin, copyWithTemplate, create, createdAt, duplicated, filterId, fromJson (+10 more)

### Community 26 - "Skin Panel Painting"
Cohesion: 0.11
Nodes (17): ../../core/render/skin_painter.dart, build, captionColor, captionText, colors, h, label, layout (+9 more)

### Community 27 - "Photo Panel Actions"
Cohesion: 0.11
Nodes (17): int?, build, canRemove, FotoPanel, icon, label, onBooth, onCrop (+9 more)

### Community 28 - "Strip Thumbnails"
Cohesion: 0.12
Nodes (16): ../../core/image/image_loader.dart, double get, build, catalogBase, height, loader, mode, paint (+8 more)

### Community 29 - "Image Loader Backends"
Cohesion: 0.13
Nodes (16): AssetImageLoader, bundled, BundledImageLoader, _cachedFile, catalogBase, CatalogueImageLoader, clear, codec (+8 more)

### Community 30 - "Projects Repository"
Cohesion: 0.12
Nodes (16): build, byId, create, duplicate, _patch, ProjectsNotifier, projectsProvider, remove (+8 more)

### Community 31 - "Template Picker"
Cohesion: 0.12
Nodes (15): AppEnv, Catalogue, ../../data/repositories/project_repository.dart, catalogue, _category, _categoryKeys, _chips, createState (+7 more)

### Community 32 - "Photo Cache Store"
Cohesion: 0.12
Nodes (15): Image, image_loader.dart, _blank, clear, coverCrop, _crop, _full, _lut (+7 more)

### Community 33 - "Theme And Dialogs"
Cohesion: 0.14
Nodes (12): ../../core/catalogue/models.dart, ../../l10n/strings.dart, buildAppTheme, scheme, c, showRenameProjectDialog, activeId, build (+4 more)

### Community 34 - "Shared Panel Widgets"
Cohesion: 0.13
Nodes (15): _AssetSticker, _ShapeSticker, _PreviewFill, _Rail, _RailButton, _Shutter, ColorSectionRow, ProBadge (+7 more)

### Community 35 - "Skin Picker Panel"
Cohesion: 0.14
Nodes (13): Color, LayoutTemplate, activeSkinId, bgOptions, bgSelected, build, captionPreview, captionPreviewColor (+5 more)

### Community 36 - "Filter Picker Panel"
Cohesion: 0.14
Nodes (13): ../../core/filter/lut_filter.dart, ../../core/image/photo_source.dart, activeId, build, crop, FilterPanel, filters, hasSelection (+5 more)

### Community 37 - "Adjust Panel"
Cohesion: 0.15
Nodes (13): ../../core/render/photo_adjust.dart, adjust, AdjustPanel, _AdjustPanelState, build, createState, hasSelection, onApplyAll (+5 more)

### Community 38 - "Project Persistence"
Cohesion: 0.18
Nodes (12): Project, key, load, MemoryProjectStore, ProjectStore, _rows, save, SharedPrefsProjectStore (+4 more)

### Community 39 - "Windows Native Runner"
Cohesion: 0.24
Nodes (9): _In_, _In_opt_, vector, wWinMain(), string, wchar_t, CreateAndAttachConsole(), GetCommandLineArguments() (+1 more)

### Community 40 - "Project Card Menu"
Cohesion: 0.18
Nodes (10): IconData, build, danger, icon, item, label, ProjectMenuItem, _ProjectMenuRow (+2 more)

### Community 41 - "Web App Manifest"
Cohesion: 0.18
Nodes (10): background_color, description, display, icons, name, orientation, prefer_related_applications, short_name (+2 more)

### Community 42 - "Agent Working Agreement"
Cohesion: 0.22
Nodes (8): AGENTS.md — Jembooth, Don't, Konvensi wajib, Perintah, Peta arsitektur, Reusability contract (wajib untuk komponen baru/ubah), Router gate (`lib/core/router/app_router.dart`), State (Riverpod 3, tanpa StateProvider)

### Community 43 - "App Bootstrap"
Cohesion: 0.22
Nodes (8): app.dart, core/env/app_env.dart, env, main, prefs, _run, svc, package:sentry_flutter/sentry_flutter.dart

### Community 44 - "Empty State Widget"
Cohesion: 0.22
Nodes (8): actionLabel, build, EmptyState, illustration, onAction, subtitle, title, Widget?

### Community 45 - "Caption Panel"
Cohesion: 0.22
Nodes (8): build, CaptionPanel, controller, onTextChanged, show, useDate, panel_widgets.dart, TextEditingController

### Community 46 - "Custom Painters"
Cohesion: 0.25
Nodes (8): CustomPainter, _LutPainter, SkinPainter, _ImagePainter, _ShapePainter, _DressedPainter, _SchematicPainter, _LayersPainter

### Community 47 - "Design System Doc"
Cohesion: 0.25
Nodes (7): Aturan tambah komponen baru, Canvas / strip (bukan Material standar), DESIGN_SYSTEM.md — Jembooth, Foto / filter, Komponen standar, Token angka (`AppTokens`), Warna

### Community 48 - "Localization Strings"
Cohesion: 0.25
Nodes (7): appLocales, lang, languageNames, m, _strings, tr, package:flutter/widgets.dart

### Community 49 - "Photo Source Model"
Cohesion: 0.29
Nodes (6): ImageProvider, file, image, key, memory, PhotoSource

### Community 50 - "Strip Exporter"
Cohesion: 0.33
Nodes (5): dart:typed_data, dart:ui, capture, StripExporter, package:flutter/rendering.dart

### Community 51 - "Reuse Audit Doc"
Cohesion: 0.33
Nodes (5): Data / service, REUSE_AUDIT.md — Jembooth, Screen (dominan tidak reusable — wajar, tapi harus tipis), Urutan Fase B (selesai semua), Widget / render

### Community 52 - "Editor Tool Rail"
Cohesion: 0.33
Nodes (5): editor_controller.dart, EditorTool, build, tool, ToolRail

### Community 53 - "Desktop CMake Builds"
Cohesion: 0.47
Nodes (6): Linux project-level CMake build configuration, Linux Flutter library CMake build steps, Linux runner executable CMake target, Windows project-level CMake build configuration, Windows Flutter library CMake build steps, Windows runner executable CMake target

### Community 54 - "Shared Abstractions"
Cohesion: 0.40
Nodes (5): Catalogue and loadCatalogue provider, ImageLoader abstraction (AssetImageLoader, CatalogueImageLoader, BundledImageLoader), ProjectsNotifier and ProjectStore, TemplateLayers widget, shared_preferences dependency

### Community 55 - "Canvas Render Pipeline"
Cohesion: 0.40
Nodes (5): PhotoSource and PhotoImageCache, StickerLayer, StripExporter, StripThumb and MiniStripThumb merge, TemplateCanvas

### Community 56 - "Camera Permission View"
Cohesion: 0.40
Nodes (4): build, CameraPermissionView, onRetry, VoidCallback

## Knowledge Gaps
- **648 isolated node(s):** `flutter_controller_`, `project_`, `child_content_`, `quit_on_close_`, `window_handle_` (+643 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **16 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `LayoutTemplate` connect `Skin Picker Panel` to `Editor Controller State`, `Catalogue Data Models`, `Photo Capture And Export`, `Template Canvas`, `Sticker Layer Assets`, `Image Loading Cache`, `Template Layer Overlays`, `Skin Panel Painting`, `Strip Thumbnails`, `Template Picker`?**
  _High betweenness centrality (0.026) - this node is a cross-community bridge._
- **Why does `ProjectsNotifier` connect `Projects Repository` to `Environment Config`?**
  _High betweenness centrality (0.014) - this node is a cross-community bridge._
- **Why does `Project` connect `Project Persistence` to `Project Data Model`?**
  _High betweenness centrality (0.013) - this node is a cross-community bridge._
- **What connects `flutter_controller_`, `project_`, `child_content_` to the rest of the system?**
  _648 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Windows Plugin Registration` be split into smaller, more focused modules?**
  _Cohesion score 0.0597567424643046 - nodes in this community are weakly interconnected._
- **Should `Editor Controller State` be split into smaller, more focused modules?**
  _Cohesion score 0.03773584905660377 - nodes in this community are weakly interconnected._
- **Should `macOS Flutter Embedding` be split into smaller, more focused modules?**
  _Cohesion score 0.04846938775510204 - nodes in this community are weakly interconnected._