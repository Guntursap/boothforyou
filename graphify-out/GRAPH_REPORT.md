# Graph Report - jembooth  (2026-11-26)

## Corpus Check
- Large corpus: 578 files · ~255,410 words. Semantic extraction will be expensive (many Claude tokens). Consider running on a subfolder.

## Summary
- 398 nodes · 508 edges · 26 communities (23 shown, 3 thin omitted)
- Extraction: 96% EXTRACTED · 4% INFERRED · 0% AMBIGUOUS · INFERRED: 22 edges (avg confidence: 0.8)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- Windows Runner Shell
- Catalogue Data Models
- Apple Runners and Tests
- Editor Page UI
- Home and App Navigation
- Catalogue Repository Loading
- Linux Runner Shell
- Billing and Credits Service
- Strip Canvas Rendering
- Environment Configuration
- App Delegates
- Windows Entry Utilities
- Web Manifest PWA
- Project Docs and Manifests
- App Bootstrap Init
- Paywall and Purchases
- App Wiring and Env
- Strip Export Pipeline
- Desktop CMake Builds
- Windows Plugin Registration
- Android MainActivity
- Dart Nullable Type

## God Nodes (most connected - your core abstractions)
1. `Win32Window` - 22 edges
2. `MessageHandler` - 12 edges
3. `FlutterWindow` - 10 edges
4. `Create` - 10 edges
5. `WndProc` - 10 edges
6. `MessageHandler` - 9 edges
7. `_MyApplication` - 7 edges
8. `OnCreate` - 7 edges
9. `WindowClassRegistrar` - 7 edges
10. `Destroy` - 7 edges

## Surprising Connections (you probably didn't know these)
- `iOS launch screen customizable assets` --conceptually_related_to--> `Flutter web index HTML shell`  [INFERRED]
  ios/Runner/Assets.xcassets/LaunchImage.imageset/README.md → web/index.html
- `Flutter app plugin dependencies` --conceptually_related_to--> `Linux project-level CMake build configuration`  [INFERRED]
  pubspec.yaml → linux/CMakeLists.txt
- `Flutter app plugin dependencies` --conceptually_related_to--> `Windows project-level CMake build configuration`  [INFERRED]
  pubspec.yaml → windows/CMakeLists.txt
- `Bundled brand LUT template and env assets` --shares_data_with--> `Flutter web index HTML shell`  [INFERRED]
  pubspec.yaml → web/index.html
- `OnCreate` --calls--> `RegisterPlugins()`  [INFERRED]
  windows/runner/flutter_window.h → windows/flutter/generated_plugin_registrant.cc

## Import Cycles
- None detected.

## Communities (26 total, 3 thin omitted)

### Community 0 - "Windows Runner Shell"
Cohesion: 0.07
Nodes (51): Point, RECT, Size, unique_ptr, DartProject, HWND, LPARAM, LRESULT (+43 more)

### Community 1 - "Catalogue Data Models"
Cohesion: 0.05
Nodes (37): Color get, DateTime start,, double canvasW,, double x, y, w,, accent, activeAt, align, background (+29 more)

### Community 2 - "Apple Runners and Tests"
Cohesion: 0.07
Nodes (24): Cocoa, file_selector_macos, Flutter, FlutterMacOS, FlutterPluginRegistry, FlutterSceneDelegate, FlutterViewController, Foundation (+16 more)

### Community 3 - "Editor Page UI"
Cohesion: 0.07
Nodes (28): ../../core/export/strip_exporter.dart, FilterDef, billing, _boundary, build, _busy, _caption, catalogue (+20 more)

### Community 4 - "Home and App Navigation"
Cohesion: 0.08
Nodes (27): ../../core/catalogue/catalogue_repository.dart, ../editor/editor_page.dart, Future, JemboothApp, BoothEvent, EditorPage, _EditorPageState, billing (+19 more)

### Community 5 - "Catalogue Repository Loading"
Cohesion: 0.07
Nodes (26): dart:convert, dart:io, activeEvent, aliases, bundled, _bundledJson, Catalogue, categories (+18 more)

### Community 6 - "Linux Runner Shell"
Cohesion: 0.09
Nodes (22): FlPluginRegistry, FlView, GApplication, gboolean, gchar, GObject, GtkApplication, fl_register_plugins() (+14 more)

### Community 7 - "Billing and Credits Service"
Cohesion: 0.08
Nodes (23): ../catalogue/models.dart, ../env/app_env.dart, int get, announced, canUseLayout, consumeExport, _creditsKey, creditsLeft (+15 more)

### Community 8 - "Strip Canvas Rendering"
Cohesion: 0.10
Nodes (20): Color, ../../core/catalogue/models.dart, CustomPainter, LayoutTemplate, SkinDef, _align, build, _caption (+12 more)

### Community 9 - "Environment Configuration"
Cohesion: 0.12
Nodes (16): bool get, billingConfigured, catalogUrl, debugOverlay, entitlementId, freeExportMaxEdge, freeMaxPhotos, freeTrialCredits (+8 more)

### Community 10 - "App Delegates"
Cohesion: 0.16
Nodes (10): Any, FlutterAppDelegate, FlutterImplicitEngineBridge, FlutterImplicitEngineDelegate, AppDelegate, Bool, AppDelegate, Bool (+2 more)

### Community 11 - "Windows Entry Utilities"
Cohesion: 0.24
Nodes (9): _In_, _In_opt_, vector, wWinMain(), string, wchar_t, CreateAndAttachConsole(), GetCommandLineArguments() (+1 more)

### Community 12 - "Web Manifest PWA"
Cohesion: 0.18
Nodes (10): background_color, description, display, icons, name, orientation, prefer_related_applications, short_name (+2 more)

### Community 13 - "Project Docs and Manifests"
Cohesion: 0.25
Nodes (8): Dart analyzer and linter configuration, iOS launch screen customizable assets, Bundled brand LUT template and env assets, flutter_lints recommended lint set, jembooth Flutter package manifest, Flutter online documentation and learning resources, jembooth README Flutter starter project, Flutter web index HTML shell

### Community 14 - "App Bootstrap Init"
Cohesion: 0.25
Nodes (7): app.dart, billing, env, init, main, package:flutter_dotenv/flutter_dotenv.dart, package:sentry_flutter/sentry_flutter.dart

### Community 15 - "Paywall and Purchases"
Cohesion: 0.25
Nodes (7): ChangeNotifier, core/billing/billing_service.dart, BillingService, billing, build, Offerings, package:purchases_flutter/purchases_flutter.dart

### Community 16 - "App Wiring and Env"
Cohesion: 0.29
Nodes (6): core/env/app_env.dart, features/home/home_page.dart, billing, build, env, AppEnv

### Community 17 - "Strip Export Pipeline"
Cohesion: 0.29
Nodes (6): dart:typed_data, dart:ui, capture, StripExporter, package:flutter/material.dart, package:flutter/rendering.dart

### Community 18 - "Desktop CMake Builds"
Cohesion: 0.43
Nodes (7): Linux project-level CMake build configuration, Linux Flutter library CMake build steps, Linux runner executable CMake target, Flutter app plugin dependencies, Windows project-level CMake build configuration, Windows Flutter library CMake build steps, Windows runner executable CMake target

## Knowledge Gaps
- **158 isolated node(s):** `env`, `billing`, `build`, `env`, `_prefs` (+153 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **3 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `AppEnv` connect `App Wiring and Env` to `Environment Configuration`, `Editor Page UI`, `Home and App Navigation`, `Billing and Credits Service`?**
  _High betweenness centrality (0.052) - this node is a cross-community bridge._
- **Why does `FlutterWindow` connect `Windows Runner Shell` to `Apple Runners and Tests`?**
  _High betweenness centrality (0.051) - this node is a cross-community bridge._
- **Are the 4 inferred relationships involving `MessageHandler` (e.g. with `Destroy` and `GetClientArea`) actually correct?**
  _`MessageHandler` has 4 INFERRED edges - model-reasoned connections that need verification._
- **Are the 2 inferred relationships involving `Create` (e.g. with `Destroy` and `UpdateTheme`) actually correct?**
  _`Create` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Are the 2 inferred relationships involving `WndProc` (e.g. with `GetThisFromHandle` and `MessageHandler`) actually correct?**
  _`WndProc` has 2 INFERRED edges - model-reasoned connections that need verification._
- **What connects `env`, `billing`, `build` to the rest of the system?**
  _158 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Windows Runner Shell` be split into smaller, more focused modules?**
  _Cohesion score 0.06594071385359952 - nodes in this community are weakly interconnected._