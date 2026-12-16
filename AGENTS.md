# AGENTS.md — BoothForYou

Satu-satunya sumber aturan untuk AI agent di repo ini. `CLAUDE.md` hanya
mengimpor file ini. Standar tampilan ada di `docs/DESIGN_SYSTEM.md` (wajib dibaca
saat menyentuh UI). Peta alur data ada di `docs/ARCHITECTURE.md`.
Stack: Flutter + Riverpod 3 + GoRouter. Locale default `id`, tema default dark.

## 1. Lingkup

- Yang boleh diubah: `lib/`, `test/`, `assets/`, `docs/`, `pubspec.yaml`.
- Jangan sentuh: `build/`, `.dart_tool/`, `graphify-out/` (hasil tool), `ref_*`
  (materi referensi desain, read-only), `packages/in_app_review/` (vendored —
  upgrade sendiri, bukan saat mengerjakan fitur).
- Folder platform (`android/`, `ios/`, `macos/`, `windows/`, `linux/`, `web/`)
  hanya bila tugasnya memang native/config.
- Jangan buat file catatan sesi, backup, atau scratch di repo. Pakai `/tmp`.
- Jangan commit `.env`. Semua key-nya publik dan ikut terbundel di binary;
  jangan pernah taruh secret server-side di sana.

## 2. Cara kerja (wajib)

1. **Paham dulu, baru kerjakan.** Berhenti dan tanya hanya bila jawabannya
   mengubah hasil: permintaan ambigu tanpa gejala, file/simbol tidak ditemukan,
   atau akan mengubah perilaku yang sudah berjalan (poin 4). Selain itu pakai
   default standar dan tulis asumsinya di laporan.
2. Baca seperlunya. Pertanyaan arsitektur: `graphify query "<pertanyaan>"` dulu,
   baru grep/`lsp`. Baca `docs/ARCHITECTURE.md` sebelum menebak alur data.
3. **Perubahan terkecil** yang menyelesaikan task. Tanpa refactor/format/abstraksi
   "sekalian". Temuan di luar scope dicatat di laporan, tidak diperbaiki.
4. **Jangan ubah perilaku berjalan** (hasil render, data tersimpan, alur navigasi)
   kecuali diminta. Curiga bug → catat. Tidak tahu → tulis `UNKNOWN`.
5. **Jangan mengarang.** Pakai hanya API/helper/model yang ada (cek dulu di
   `lib/`). Tidak ada → tulis "tidak ditemukan", jangan bikin pengganti diam-diam.
6. **Ikuti pola yang ada.** Screen tipis + widget murni + provider; jangan bikin
   pola baru untuk satu kebutuhan.
7. File widget >100 baris wajib split (view + painter/controller). File kode
   l10n/model boleh lebih.

## 3. Bukti & laporan

**Selesai = permintaan terpenuhi**, bukan sekadar `flutter analyze` hijau.
Sebelum lapor, cocokkan tiap butir permintaan dengan bukti nyata (output perintah
atau langkah manual + hasil yang dilihat). Tidak terbukti → `BELUM DIVERIFIKASI`.

- `flutter analyze` = kode tidak rusak, bukan fitur terbukti. Jalankan minimal pada
  folder yang diubah (`flutter analyze lib/features/x`).
- Test: jalankan **file test yang menyentuh perubahan + caller-nya**
  (peta di `docs/ARCHITECTURE.md` §9). Full suite hanya bila tidak ada yang lebih sempit.
- Edge case yang disebut user wajib dijalankan (test, script sementara, atau
  `flutter run`), bukan hanya dinalar.
- UI harus dilihat: `flutter run` / screenshot test, bukan asumsi.

Laporan akhir (maks ~15 baris, tanpa preamble):

```
## Yang diubah   — <file>: <1 baris>
## Bukti         — <tiap butir permintaan>: terpenuhi / tidak + bukti
## Belum diverifikasi — <hal> atau "-"
## Risiko        — <risiko nyata> atau "-"
```

## 4. Perintah

```sh
flutter pub get
flutter run
flutter analyze                                   # atau scoped ke folder yang diubah
flutter test test/<file>_test.dart                # sempit; full suite hanya bila perlu
flutter run --dart-define=FORCE_ONBOARDING=true   # debug gate onboarding tanpa hapus data
```

`FORCE_ONBOARDING` hanya mengabaikan seed disk di `main.dart`; gate router tidak diubah.
`.env` dibundle sebagai asset; semua key punya default kode (`AppEnv`), app tetap
jalan tanpa `.env`.

Rilis APK + update Android: ikuti `docs/DEPLOY.md` (keystore
`android/key.properties`, tag `vX.Y.Z+B`, GitHub Release + digest SHA-256,
`.env` `APP_UPDATE_REPO`).

## 5. Arsitektur

```
lib/
  main.dart / app.dart        # bootstrap: dotenv → AppEnv → ProviderScope seed → BoothForYouApp
  core/
    env/app_env.dart          # sentryDsn, sentryTracesRate, debugOverlay
    router/app_router.dart    # /splash → /language → /welcome → /home, + /new,
                              #   /editor, /booth, /settings(/language), /__preview
    catalogue/                # models.dart + catalogue_repository.dart (bundled-only)
    export/strip_exporter.dart# RepaintBoundary → PNG, param maxEdge
    filter/lut_filter.dart    # FilteredPhoto: shader LUT + PhotoAdjust + SlotCrop
    render/                   # skin_painter, sticker_layer, photo_adjust, sticker/
    theme/                    # app_theme.dart (ColorScheme), app_tokens.dart
  features/                   # onboarding, home, capture, editor, preview, settings (screen tipis)
  data/
    providers/app_providers.dart      # env, prefs, Seed<T>, catalogueProvider
    repositories/                     # project_repository, project_store, project_photos
    models/                           # project.dart, project_look.dart, export_preset.dart
  components/                 # empty_state, project_tile, project_menu — murni, lintas fitur
  widgets/                    # template_canvas (+layers), canvas/, ui/, strip_thumb
  l10n/strings.dart           # 15 locale, akses via tr(context, key)
```

Arah dependensi: `features` → `components`/`widgets` → `core`/`data`.
Jangan balik arah. Jangan import antar `features`: editor memakai `PhotoCapture`
(`GalleryPhotoCapture` di core, `BoothPhotoCapture` dengan opener di-inject).
`importFromGallery` ada di `core/image/photo_import.dart`.
Alur render, sesi editor, persistensi, dan export: `docs/ARCHITECTURE.md`.

## 6. Resep

| Kebutuhan | Langkah |
|---|---|
| Screen/route baru | Screen di `features/<x>/`, daftar `GoRoute` di `app_router.dart`; kalau perlu gate/redirect, ubah `redirect` + test gate |
| State baru | `Seed<T>` (bukan `StateProvider`), tambah override di `main.dart` bila perlu seed disk |
| Data persisten | Tambah key di `PreferencesService`, jangan baca `SharedPreferences` dari widget |
| Widget komponen | Ikuti reusability contract (§13), taruh di `components/` atau `widgets/`, dokumentasikan |
| Aset + katalog | Daftar di `pubspec.yaml` + JSON terkait (`assets/templates/*.json`), lalu refresh graph |
| String UI | Key baru = 15 locale di `lib/l10n/strings.dart`, akses `tr(context, 'key')` |
| Export varian | `ExportPreset` (`lib/data/models/export_preset.dart`), jangan hardcode angka di layar |
| Panel editor | `features/editor/panels/`, tinggi sheet per tool dijaga `editor_panel_height_test.dart` |

## 7. State (Riverpod 3, tanpa StateProvider)

```dart
class Seed<T> extends Notifier<T> { ... }
// main.dart override seed dari disk:
localeCodeProvider.overrideWith(() => Seed(resolveLocale(svc.languageCode)))
// layar tulis: ref.read(xxxProvider.notifier).value = v;
// layar baca:  ref.watch(xxxProvider)
```

Provider: `envProvider`, `sharedPrefsProvider`, `prefsServiceProvider`,
`localeCodeProvider` (hasil resolve, tidak pernah `'system'`),
`rawLocaleProvider` (`'system'` atau kode), `languageChosenProvider`,
`onboardingDoneProvider`, `exportFormatProvider` (`jpg`/`png`),
`exportSizeProvider` (`medsos`/`full`/`strip`/`photo`),
`themeModeProvider` (`system`/`light`/`dark`), `catalogueProvider`,
`projectsProvider`. `resolveLocale('system')` → bahasa device bila ada di
`appLocales`, else `en`.

## 8. Router gate (`lib/core/router/app_router.dart`)

- `/splash` dan `/__preview` (dev parity) bebas gate; splash sendiri yang
  meneruskan ke `/language`, `/welcome`, atau `/home`.
- Belum pilih bahasa → paksa `/language`.
- Sudah pilih, belum onboarding → hanya `/language`, `/welcome`.
- Sudah onboarding → `/language` dan `/welcome` redirect ke `/home`.
- `/editor` terima `extra: {env, catalogue, template, projectId}` — wajib semua.
- `/booth` ambil `frames` dari query (`?frames=4`, default 4); `/settings/language`
  buka `LanguageScreen(settingsMode: true)`.

## 9. Konvensi wajib

1. String UI: `tr(context, 'key')`. Tambah key = tambah 15 locale di
   `lib/l10n/strings.dart` (`id,en,ar,de,es,fr,hi,ja,ko,pt,ru,th,tr,vi,zh`).
   Jangan hardcode teks Indonesia.
2. Import Material lewat `package:material_ui/material_ui.dart`
   (`package:flutter/material.dart` deprecated di SDK ini).
3. Warna: `Theme.of(context).colorScheme.*`; aksen onboarding memakai
   `EditorialTokens.orange` (#F0A35E = primary tema gelap, latar onboarding
   selalu hitam). Token angka: `AppTokens` (`radiusCard 16`, `pad 20`).
   Lihat `docs/DESIGN_SYSTEM.md`.
4. Aset baru: daftarkan di `pubspec.yaml` + JSON katalog yang relevan.
   LUT tile → `assets/luts/` (png), artwork skin → `assets/templates/skins/<id>/`
   (webp), strip → `assets/templates/strips/` (webp), shader → `assets/shaders/`.
5. Model `Project`: jangan set `photoCount/updatedAt` manual — pakai
   `touched()`. Copy = `duplicated(count)`. Rename = `renamed(name)`.
6. Export: selalu via `StripExporter.capture(boundaryKey, maxEdge: ...)`.
   `maxEdge` dari `ExportPreset.resolve(sizeId).edgeFor(canvasLongest)`.
   `medsos=1440 jpg`, `full=native x2`, `strip/photo=1800`.
7. Katalog bundled saja (`loadCatalogue` baca `assets/templates/`), tanpa
   remote overlay. Akses template selalu via `catalogue.templateById(resolveId(id))`
   agar alias jalan. Skin musiman via `seasonalSkins(season)`.
8. Caption tanggal: `CaptionDef.resolve(now)` → `"27 NOV 2026"`. Jangan format manual.

## 10. Jebakan (sudah pernah menggigit)

- **Export chrome.** Capture `RepaintBoundary` hanya subtree kanvas; pakai
  `hideChrome: true` dan jangan render tombol/ring di dalam boundary.
- **Radius slot.** Jangan duplikat rumus painter — pakai `SlotRect.displayRadius(s)`.
- **Skin id bentrok.** Urutan = `skins/themes.json` dulu, lalu `skins.json`;
  id legacy yang bentrok dengan tema disaring, jadi skin legacy baru wajib
  bersufiks (`kawung_legacy`). Jangan "perbaiki" urutan itu.
- **`FilledButton` di dalam Row.** Tema memasang `minimumSize: Size(infinity, 60)`;
  di dalam Row jadi constraint tak hingga. Override ke intrinsic (lihat
  `editorial_button.dart`).
- **Gate onboarding.** Jangan bypass `redirect` untuk test cepat; pakai
  `FORCE_ONBOARDING`.
- **`'system'` di locale.** `localeCodeProvider` menyimpan hasil resolve;
  `'system'` hanya ada di `rawLocaleProvider`.
- **photoCount drift.** Folder proyek adalah sumber benar untuk foto;
  setelah sync, selaraskan `photoCount` lewat `touch(photoCount: ...)`.
- **Tulis look terlalu sering.** Persist menunggu debounce 300 ms; jangan
  menulis SharedPreferences tiap frame.
- **`rootBundle` di widget.** Aset gambar lewat `AssetImageLoader` yang bisa
  di-inject, supaya test bisa memuat aset sendiri.
- **File JSON katalog tidak menghasilkan node graph.** Wajar (bukan kode);
  jangan dianggap graph rusak.
- **`templates.json` tanpa gate.** Jangan tulis geometri hasil fitting tanpa
  gate plausibility (slot di dalam kanvas, `height/width > 0`); pass tanpa gate
  pernah menghasilkan slot `height: 0.0` dan kanvas 779×6.5. Revert + fit ulang,
  jangan patch.
- **Audit nol bukan bukti.** Ukur capture device (`tools/preview.sh`,
  `PREVIEW_DEVICE=<id>`) dan bandingkan frame yang dirender, bukan model.
- **Simpan skalar hasil ukur** (`x`, `width`, `bandFit`), bukan rect turunan
  ring yang bisa terpotong decor. Layout absolut pakai rect + `anchorY` sampai
  fixed point. Verifikasi nama layout pada capture sebelum fitting; tolak rect
  di luar kanvas.

## 11. Testing

- Peta file test per area: `docs/ARCHITECTURE.md` §9.
- Jalankan test yang menyentuh perubahan + caller-nya; jangan full suite tanpa alasan.
- Test baru hanya bila diminta atau untuk edge case yang disebut user. Test harus
  menangkap bug yang terlihat konsumen (bukan wiring/source text/tautan default).
- Test yang menyentuh aset wajib inject loader; gunakan pola store in-memory
  untuk proyek (`project_store_test.dart`).

## 12. Glosarium

| Istilah | Arti |
|---|---|
| Template / layout | Kanvas + slot + layer dekorasi (`LayoutTemplate`); `strip` = photobooth, `photo` = cetak tunggal |
| Slot | Lubang foto di kanvas (`SlotRect`), satu foto per slot, urut index |
| Skin / bingkai | Dressing kanvas (`SkinDef.raw`): band header, artwork, warna slot |
| Tema | Kelompok skin (`SkinDef.theme`) untuk picker musiman |
| Decor / stiker | `stickerSlots` layout + `core/render/sticker/` (die-cut, shape, image) |
| Filter / LUT | `FilterDef.lut` → tile `assets/luts/*.webp` → shader `assets/shaders/lut_filter.frag` |
| Atur / adjust | `PhotoAdjust`: intensity, brightness, contrast, saturation, warmth, vignette, grain |
| Caption | Teks + tanggal di kanvas (`CaptionDef`, `CaptionDef.resolve(now)`) |
| Look | Hasil edit tersimpan (`ProjectLook`): filter, mirror, adjust per slot + caption |
| Crop | Pan/zoom per slot (`SlotCrop`, key `scale\|dx\|dy`) |
| Dressed / schematic | `StripThumb` dengan skin asli vs sketsa untuk tile Home |
| Booth | Sesi foto 4 frame (`/booth?frames=N`) yang mengembalikan `List<File>` |
| Seed | `Seed<T>`: notifier untuk state persisten sederhana |

## 13. Reusability contract (wajib untuk komponen baru/ubah)

- [ ] Widget murni: input = constructor param, output = callback.
      Larangan di dalam widget: `http`, `File`, `SharedPreferences`,
      `loadCatalogue()`, `ref.watch(prefsServiceProvider)`.
- [ ] Gambar masuk sebagai `ImageProvider`/`Uint8List`, bukan `File`/path.
      IO + cache milik service (`AssetImageLoader`/`photo_cache`), bukan `State`.
- [ ] Punya mode pasif: `onTap`/`onSlotTap` nullable → null = read-only,
      bisa dipakai di preview/thumb tanpa bawa gesture.
- [ ] Ukuran terkontrol dari luar: param `width` (tinggi diturunkan dari
      aspek kanvas `canvasH/canvasW`), tidak baca `MediaQuery` sendiri
      kecuali itu memang screen.
- [ ] File widget >100 baris wajib split (view + painter/controller).
- [ ] Public API didokumen di `docs/DESIGN_SYSTEM.md` (design system) atau
      doc-comment (components): param wajib/opsional + contoh 10 baris.

## 14. Prinsip desain

Ikuti kebutuhan nyata, bukan dogma. Pecah file karena batas ukuran dan
keterbacaan, bukan karena harus memenuhi SOLID. Satu file = satu alasan
ubah yang jelas itu cukup; jangan memaksakan interface, abstract class,
atau lapisan tambahan demi "SRP/OCP/DIP". Kalau ragu antara abstraksi
baru dan kode langsung: pilih kode langsung yang terbaca. Batas >100
baris tetap berlaku.

## 15. Don't

- Jangan tambah abstraksi/interface hanya untuk memenuhi prinsip SOLID.
- Jangan bypass router gate untuk "test cepat".
- Jangan tambah `StateProvider` (Riverpod 3 tidak ada) — pakai `Seed<T>`.
- Jangan simpan `'system'` ke `localeCodeProvider`.
- Jangan duplikat painter radius slot — pakai `SlotRect.displayRadius(s)`.
- Jangan tambah locale tanpa update `appLocales` + `languageNames`.
- Jangan aktifkan Sentry tanpa update privacy policy + Play Data safety form.
- Jangan edit `graphify-out/` manual; jalankan `graphify update`.
- Jangan commit perubahan `lib/`/`test/` langsung di `main`.

## 16. Git

- Jangan ubah `lib/` atau `test/` langsung di `main`. Buat branch dulu
  (`git switch -c feat/<slug>`) atau worktree terpisah.
- Tanpa diminta: jangan `git commit`, `git push`, atau buat PR. Serahkan
  diff + hasil test ke user.
