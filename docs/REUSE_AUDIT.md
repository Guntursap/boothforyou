# REUSE_AUDIT.md — Jembooth

Status reusability per komponen. Target: tiap komponen bisa dipakai di
screen/project lain tanpa copy-paste dan tanpa dependensi tersembunyi.
Kontrak: lihat "Reusability contract" di `AGENTS.md`.

Legenda: ✅ reusable · ⚠️ bisa dipakai tapi bawa beban · ❌ tidak reusable.

## Widget / render

| Komponen | Status | Blocker | Rencana (Fase B/C) |
|----------|--------|---------|---------------------|
| `TemplateLayers` (`lib/widgets/template_layers.dart`) | ✅ | IO di `AssetImageLoader`; param `loader` opsional, default `CatalogueImageLoader(catalogBase)` per-catalogBase | Selesai Fase B langkah 1 |
| `FilteredPhoto` (`lib/core/filter/lut_filter.dart`) + `PhotoSource`/`PhotoImageCache` (`lib/core/image/`) | ✅ bersyarat | Input `PhotoSource` (`File`/`Memory` factory, `ImageProvider`+key+`readBytes`); cache bounded injectable; `maxEdge`/`lutLoader` param; `TemplateCanvas.photos` → `List<PhotoSource?>`, editor map `File` di boundary | Selesai Fase B langkah 3 |
| `TemplateCanvas` (`lib/widgets/template_canvas.dart`) | ⚠️ | Render + gesture crop + skin + sticker + caption satu `State` (~262 ln); `_crops` internal tak bisa di-restore | Split: `StripView` murni (read-only) + `EditableStrip` (gesture + controller `SlotCrop` eksternal) |
| `StripThumb` (`lib/widgets/strip_thumb.dart`) | ✅ | `MiniStripThumb`+`TemplatePreview` digabung (`schematic`/`dressed`), painter dipindah verbatim, radius tetap via `displayRadius` | Selesai Fase B langkah 2; file lama dihapus |
| `SkinPainter`/`SkinBackground` | ✅ bersyarat | Tile lewat `AssetImageLoader` (param `loader`, default `BundledImageLoader`); `SkinPainter` tetap murni | Selesai Fase B langkah 1 |
| `StickerLayer` | ✅ | Webp lewat `AssetImageLoader` (param `loader`, default `BundledImageLoader`); cache statis dihapus; placement seeded PRNG tetap | Selesai pengunci; semua loader widget via `ImageLoader` |
| `PhotoAdjust`/`SlotCrop`/`pickDefaultSkin` | ✅ | Value object murni, `uniforms` terdokumentasi | Jangan kotori dengan IO; `pickDefaultSkin` tetap pure |

## Screen (dominan tidak reusable — wajar, tapi harus tipis)

| Screen | Status | Blocker | Rencana |
|--------|--------|---------|---------|
| `EditorPage` + `EditorController` + `panels/` | ✅ | State+logika di `editor_controller.dart` (ChangeNotifier, tanpa context); 7 file panel murni di `panels/` (`foto/layout/skin/filter/adjust/caption/tool_rail` + `panel_widgets`); page ±330 ln wiring (Riverpod, nav, export) | Selesai Fase B langkah 5 |
| `home_screen.dart` + `components/` | ✅ | `EmptyState`/`ProjectTile`/`ProjectMenu` di `lib/components/`; katalog via `catalogueProvider` (single-flight, refresh via invalidate); `_EmptyState`/`_ProjectCard`/`_MenuRow`/dead method dihapus | Selesai Paket 2+3 |
| `PhotoCapture` + `/booth` route | ✅ | Interface `capture(slots, aspect)`; editor opener via `context.push('/booth?frames=N')`; tidak ada import antar-fitur tersisa kecuali type `BoothScreen` di router | Selesai Paket 3 |

## Data / service

| Komponen | Status | Blocker | Rencana |
|----------|--------|---------|---------|
| `ProjectsNotifier` + `ProjectStore` (`project_repository.dart`, `project_store.dart`) | ✅ | Store interface (`load` sync non-blocking/`save`); `SharedPrefsProjectStore` (key `projects_v1`) default via `projectStoreProvider`, `MemoryProjectStore` untuk test; notifier + caller tak berubah | Selesai Fase B langkah 4 |
| `Catalogue`/`loadCatalogue` + `catalogueProvider` | ✅ | Single-flight via provider; `catalogBaseOf()` sentral. Perilaku penting: skin id duplikat (skins.json vs themes.json, mis. `kawung`) collapse by id — LAST value menang, posisi pertama dipertahankan (theme `Batik Kawung` menimpa base `Kawung`). Disengaja, terverifikasi di device 2026-11-28: 16/16 bingkai + override render benar |
| `StripExporter` | ✅ | Murni (`RepaintBoundary` → PNG, `maxEdge`, clamp ratio 0.5–4.0) | Tambah helper `edgeFor(canvasLongest, sizeId)` dari `ExportPreset` agar caller tidak hitung manual |
| `PreferencesService`/`Seed<T>` | ✅ | Tipis, key terdokumentasi | Pertahankan; jangan tambah getter tanpa default |

## Urutan Fase B (selesai semua)

1. ✅ `ImageLoader` + migrasi `TemplateLayers` + `SkinBackground`.
2. ✅ `StripThumb` gabungan; file lama dihapus.
3. ✅ `PhotoSource`/`PhotoImageCache` + migrasi `FilteredPhoto`/`TemplateCanvas`.
4. ✅ `ProjectStore` + migrasi `ProjectsNotifier`.
5. ✅ `EditorController` + 7 panel; `EditorPage` tinggal wiring.
