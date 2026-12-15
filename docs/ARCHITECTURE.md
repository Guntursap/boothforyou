# ARCHITECTURE.md — BoothForYou

Peta teknis untuk agent. Aturan kerja ada di `AGENTS.md`; standar tampilan di
`docs/DESIGN_SYSTEM.md`. File ini menjelaskan **alur data dan siapa pemilik state**,
supaya agent tidak perlu menebak dari nama file.

## 1. Bootstrap

```
main.dart
  dotenv.load (asset, boleh hilang)
  AppEnv.fromDotEnv()            lib/core/env/app_env.dart
  SharedPreferences → PreferencesService
  ProviderScope(overrides: Seed(...))   seed dari disk, FORCE_ONBOARDING=true → false
  BoothForYouApp                 app.dart (MaterialApp.router + 2 tema)
  routerProvider                 lib/core/router/app_router.dart
```

`Seed<T>` = `Notifier<T>` dengan satu field `value`. Seed di-override di
`main.dart`, layar menulis lewat `ref.read(p.notifier).value = v`.

## 2. State

| Provider | Isi | Pemilik tulis |
|---|---|---|
| `envProvider` | `AppEnv` | override saat bootstrap |
| `sharedPrefsProvider` / `prefsServiceProvider` | `SharedPreferences` / wrapper | bootstrap |
| `localeCodeProvider` | locale hasil resolve (tidak pernah `'system'`) | language screen |
| `rawLocaleProvider` | `'system'` atau kode | language screen (mode settings) |
| `languageChosenProvider`, `onboardingDoneProvider` | gate onboarding | language screen, welcome |
| `exportFormatProvider`, `exportSizeProvider`, `themeModeProvider` | preferensi settings | settings |
| `catalogueProvider` | `FutureProvider<Catalogue>` single-flight | — |
| `projectsProvider` | `ProjectsNotifier` (`List<Project>`) | `ProjectsNotifier` via `ProjectStore` |

Aturan: layar/widget membaca lewat `ref.watch`, menulis lewat `notifier`.
Widget murni (components/widgets) tidak boleh menyentuh provider atau IO.

## 3. Katalog

```
assets/templates/{templates,skins,filters,events}.json + skins/themes.json
  → loadCatalogue()                      lib/core/catalogue/catalogue_repository.dart
  → Catalogue{templates,skins,filters,events,aliases}
  → catalogueProvider
```

- Skin bundled tetap sumber utama. Bila `SKINS_API_BASE` diisi, `skinSyncProvider`
  mengunduh manifest + aset sekali per start (`SkinSync` → `<appSupport>/skins`,
  verifikasi sha256) dan `loadCatalogue(extraSkins: ...)` hanya **menambah** id yang
  belum ada di bundled. Kosong = fitur mati, app berperilaku persis seperti bundled
  saja. `AppImageLoader` membaca `remote://<id>/<relpath>` dari cache lokal — render
  tidak pernah menunggu jaringan.
- `resolveId(id)` memetakan alias; akses template selalu
  `catalogue.templateById(resolveId(id))`, skin `skinById`. Filter belum punya
  helper: cari di `catalogue.filters` (`firstWhere`, fallback `'none'`).
- Mode Spesial: `GET <SKINS_API_BASE>/v1/special` adalah sumber kebenaran;
  `SpecialSyncController` long-poll `GET /v1/special/wait?since=<versi>` dan
  menerapkan setiap respons (termasuk field kosong) ke provider + prefs
  (`special_anniversary`/`special_pin`/`special_message`). Tidak ada UI
  pengaturan Mode Spesial di app; ubah lewat `PUT /v1/special` di API (Bearer
  `SPECIAL_ADMIN_TOKEN`). PIN berubah → `special_unlocked` direset. Saat
  terkunci hanya skin `plain` dan template `strip_classic_3` (dasar "Siap
  pakai") yang terbuka; unlock pakai PIN atau `DDMM` tanggal jadian.
- Urutan skin = themes.json dulu lalu skins.json; id legacy yang bentrok dengan
  tema disaring, jadi id baru wajib bersufiks (`kawung_legacy`).
- `seasonalSkins(season)` untuk picker musiman; `events` punya jendela `start..end`.
- Model: `LayoutTemplate` (canvas, slots, themeSlots, layers, caption, stickerSlots,
  captionSpace), `SkinDef` (`raw` JSON dipakai painter), `FilterDef` (`lut` = nama tile),
  `BoothEvent`, `CaptionDef`.

## 4. Render chain (satu kanvas, banyak pemakai)

Pemakai: editor, strip Home (`StripThumb`), kanvas onboarding, thumbnail panel,
preview, export.

```
TemplateCanvas            lib/widgets/template_canvas.dart   (gesture + crop owner)
 └ TemplateCanvasView     widgets/canvas/template_canvas_view.dart (stateless compose)
    ├ skin dressing       core/render/skin_painter.dart      (band/artwork dari SkinDef.raw)
    ├ slot                 widgets/canvas/{slot_*,slot_style,slot_geometry}
    ├ divider layer       widgets/template_layers.dart        (z naik, fill/asset)
    ├ sticker             core/render/sticker_layer.dart + render/sticker/
    ├ caption             widgets/canvas/caption_*
    └ FilteredPhoto       core/filter/lut_filter.dart         (shader LUT + PhotoAdjust + SlotCrop)
```

- Geometri slot dipusatkan di `widgets/canvas/slot_geometry.dart`; radius slot pakai
  `SlotRect.displayRadius(s)` — jangan duplikat rumus.
- `TemplateCanvasView` stateless: state crop ada di `SlotGestureStore` milik
  `TemplateCanvas`; pemilik proyek yang mem-persist `onCropChanged`.
- `hideChrome: true` untuk export (tanpa ring/plus), `thumbnail: true` untuk tile panel.
- Foto masuk sebagai `PhotoSource` (`File`/`Uint8List` dibungkus), decode dibatasi
  `photoMaxEdge` (2048 editor/export, 512 tile Home) lewat `photo_cache`.

## 5. Sesi editor

```
EditorPage (features/editor/editor_page.dart)      wiring: nav, store, debounce
 └ EditorController (ChangeNotifier)               state murni, tanpa BuildContext/Riverpod
    layout, photos[List<File?>], skin, filters, adjusts, mirrored, crops,
    caption TextEditingController, tool, selected, undo history
 └ ProjectLook                                      hasil edit tersimpan (slot look + caption)
```

- Tulis look di-debounce 300 ms (`_onLookEdited` → `_writeLook`), flush saat `dispose`.
- Foto disalin ke folder proyek lewat `ProjectPhotos.sync`; `photoCount` diselaraskan
  ke `filledCount` supaya subtitle tile Home tidak bohong.
- Buka proyek: `_restorePhotos()` memuat file slot, `restoreCrops`, lalu look.
- Panel editor ada di `features/editor/panels/`; tinggi sheet per tool diatur di sana
  (`editor_panel_height_test.dart`).

## 6. Persistensi di disk

| Data | Lokasi | Kunci |
|---|---|---|
| Daftar proyek | SharedPreferences string-list | `projects_v1` (JSON per proyek) |
| Preferensi | SharedPreferences | `language_code`, `language_chosen`, `onboarding_done`, `export_count`, `export_format`, `export_size`, `theme_mode` |
| Foto + crop | `<app support>/projects/<projectId>/slot<N>.<ext>` + `Project.crops` | — |

`Project` menyimpan `name/templateId/skinId/filterId/photoNames/crops/look`.
Jangan set `photoCount/updatedAt` manual — pakai `touched()`; copy `duplicated(count)`,
rename `renamed(name)`.

## 7. Export

```
RepaintBoundary(GlobalKey)   → StripExporter.capture(key, maxEdge)
ExportPreset.resolve(sizeId).edgeFor(canvasLongest)
medsos: 1440 jpg · full: native ×2 png · strip/photo: 1800 png
```

Capture hanya subtree kanvas; jangan render chrome di dalam boundary.

## 8. Onboarding

```
/splash → SplashScreen → gate
/language → LanguageScreen(settingsMode: false|true)
/welcome → WelcomeScreen (PageView 3 × PageIntro|PageSkin|PageFinish + OnboardingBottomBar)
```

- Latar tetap hitam (`EditorialTokens.bg`) di tema terang maupun gelap; aksen headline,
  tombol, dan dot aktif memakai oranye brand `EditorialTokens.orange` (#F0A35E).
- Sample foto: `assets/onboarding/sample_1..6.webp` lewat `onboardingPhoto(index)`
  (bergilir, 512×512).
- Bar bawah di luar `PageView` supaya posisi tombol stabil antar halaman.

## 9. Test map (pilih yang menyentuh perubahan)

| Area | File |
|---|---|
| Router/gate/smoke | `widget_test.dart`, `app_smoke_test.dart` |
| Onboarding | `onboarding_editorial_test.dart`, `brand_screens_test.dart` |
| Editor state/crop/slot | `editor_controller_test.dart`, `editor_restore_test.dart`, `slot_*_test.dart`, `editor_panel_height_test.dart` |
| Caption | `caption_test.dart`, `caption_resolve_test.dart`, `caption_geometry_test.dart` |
| Katalog/skin | `catalogue_merge_test.dart`, `skin_*_test.dart`, `decor_tiles_test.dart` |
| Persistensi | `project_store_test.dart`, `project_photos_test.dart`, `slot_crop_persist_test.dart` |
| Capture/import/export | `booth_flow_test.dart`, `photo_import_test.dart`, `skin_capture_test.dart`, `export_preset_test.dart`, `photo_cache_test.dart`, `preview_screen_test.dart` |
| Home/settings | `home_screen_test.dart`, `home_preview_photos_test.dart`, `settings_storage_test.dart` |

Test yang menyentuh aset memakai loader injectable (`AssetImageLoader`); jangan baca
`rootBundle` langsung dari widget.

## 10. Knowledge graph

`graphify-out/graph.json` + `GRAPH_REPORT.md` berisi 2.9k node relasi kode/dokumen.
Pertanyaan arsitektur: `graphify query "<pertanyaan>"` sebelum grep manual.
Sesudah perubahan besar: `graphify update`.
