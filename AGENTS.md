# AGENTS.md — Jembooth

Sumber kebenaran untuk AI agent. Baca file ini dulu sebelum ubah apa pun.
Stack: Flutter + Riverpod 3 + GoRouter. Default locale `id`, theme default dark.

## Perintah

```sh
flutter pub get
flutter run
flutter analyze
flutter test test/widget_test.dart   # sempit; jangan full suite tanpa alasan
```

Debug alur onboarding tanpa hapus data: `flutter run
--dart-define=FORCE_ONBOARDING=true` — tiap hot restart mulai dari gate
bahasa. Gate router tidak diubah, hanya seed-nya yang diabaikan.

`.env` dibundle sebagai asset (`pubspec.yaml`). Semua key ada default kode
(`lib/core/env/app_env.dart`), app tetap jalan tanpa `.env`.
Jangan commit `.env`. Jangan taruh secret server-side di `.env` — isinya
bisa diekstrak dari binary.

## Git

- Jangan ubah `lib/` atau `test/` langsung di `main`. Buat branch dulu
  (`git switch -c feat/<slug>`) atau worktree terpisah.
- Tanpa diminta: jangan `git commit`, `git push`, atau buat PR. Serahkan
  diff + hasil test ke user.

## Peta arsitektur

```
lib/
  main.dart / app.dart        # bootstrap: dotenv → AppEnv → ProviderScope seed → BoothForYouApp
  core/
    env/app_env.dart          # AppEnv: catalogUrl, sentryDsn, tracesRate, debugOverlay
    router/app_router.dart    # /language → /welcome → /home, + /new, /editor, /settings
    catalogue/                # models.dart + catalogue_repository.dart
    export/strip_exporter.dart# RepaintBoundary → PNG, param maxEdge
    filter/lut_filter.dart    # FilteredPhoto: shader LUT + PhotoAdjust + SlotCrop
    render/                   # skin_painter.dart, sticker_layer.dart, photo_adjust.dart
    theme/                    # app_theme.dart (ColorScheme), app_tokens.dart
  features/                   # onboarding, home, capture, editor, settings — screen tipis
  data/
    providers/app_providers.dart  # env, prefs service, Seed<T> state, catalogueProvider (single-flight)
    repositories/project_repository.dart  # ProjectsNotifier via ProjectStore (lihat project_store.dart)
    models/project.dart / export_preset.dart
  components/                 # empty_state, project_tile, project_menu — murni, dipakai lintas fitur
  widgets/                    # template_canvas (+layers), strip_thumb (schematic/dressed)
  l10n/strings.dart           # 15 locale, akses via tr(context, key)
```

Arah dependensi: `features` → `components`/`widgets` → `core`/`data`.
Jangan balik arah. Jangan import antar `features`: editor pakai
`PhotoCapture` (`GalleryPhotoCapture` core, `BoothPhotoCapture`
dengan opener di-inject). `importFromGallery` di
`core/image/photo_import.dart`; base URL katalog via `catalogBaseOf()`.

## State (Riverpod 3, tanpa StateProvider)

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
`themeModeProvider` (`system`/`light`/`dark`), `projectsProvider`.
`resolveLocale('system')` → bahasa device bila ada di `appLocales`, else `en`.

## Router gate (`lib/core/router/app_router.dart`)

- Belum pilih bahasa → paksa `/language`.
- Sudah pilih, belum onboarding → hanya `/language`, `/welcome`.
- Sudah onboarding → `/language` dan `/welcome` redirect ke `/home`.
- `/editor` terima `extra: {env, catalogue, template, projectId}` — wajib semua.

## Konvensi wajib

1. String UI: `tr(context, 'key')`. Tambah key = tambah 15 locale di
   `lib/l10n/strings.dart` (`id,en,ar,de,es,fr,hi,ja,ko,pt,ru,th,tr,vi,zh`).
   Jangan hardcode teks Indonesia.
2. Warna: `Theme.of(context).colorScheme.*`. Token angka: `AppTokens`
   (`radiusCard 16`, `pad 20`). Lihat `docs/DESIGN_SYSTEM.md`.
3. Aset baru: daftarkan di `pubspec.yaml` + JSON katalog yang relevan.
   Tile webp → `assets/luts/`, shader → `assets/shaders/`.
4. Model `Project`: jangan set `photoCount/updatedAt` manual — pakai
   `touched()`. Copy = `duplicated(count)`. Rename = `renamed(name)`.
5. Export: selalu via `StripExporter.capture(boundaryKey, maxEdge: ...)`.
   `maxEdge` dari `ExportPreset.resolve(sizeId).edgeFor(canvasLongest)`.
   `medsos=1440 jpg`, `full=native x2`, `strip/photo=1800`.
6. Katalog: bundled dulu, remote overlay timpa per-id sama (`loadCatalogue`).
   Akses template selalu via `catalogue.templateById(resolveId(id))` agar
   alias jalan. Skin musiman via `seasonalSkins(season)`.
7. Caption tanggal: `CaptionDef.resolve(now)` → `"27 NOV 2026"`. Jangan format manual.

## Reusability contract (wajib untuk komponen baru/ubah)

- [ ] Widget murni: input = constructor param, output = callback.
      Larangan di dalam widget: `http`, `File`, `SharedPreferences`,
      `loadCatalogue()`, `ref.watch(prefsServiceProvider)`.
- [ ] Gambar masuk sebagai `ImageProvider`/`Uint8List`, bukan `File`/path.
      IO + cache milik service (`ImageLoader`), bukan `State`.
- [ ] Punya mode pasif: `onTap`/`onSlotTap` nullable → null = read-only,
      bisa dipakai di preview/thumb tanpa bawa gesture.
- [ ] Ukuran terkontrol dari luar: param `width` (tinggi diturunkan dari
      aspek kanvas `canvasH/canvasW`), tidak baca `MediaQuery` sendiri
      kecuali itu memang screen.
- [ ] File widget >100 baris wajib split (view + painter/controller).
- [ ] Public API didokumen di `docs/DESIGN_SYSTEM.md` (design system) atau
      doc-comment (components): param wajib/opsional + contoh 10 baris.

## Prinsip desain

Ikuti kebutuhan nyata, bukan dogma. Pecah file karena batas ukuran dan
keterbacaan, bukan karena harus memenuhi SOLID. Satu file = satu alasan
ubah yang jelas itu cukup; jangan memaksakan interface, abstract class,
atau lapisan tambahan demi "SRP/OCP/DIP". Kalau ragu antara abstraksi
baru dan kode langsung: pilih kode langsung yang terbaca. Batas >100
baris tetap berlaku.

## Don't

- Jangan tambah abstraksi/interface hanya untuk memenuhi prinsip SOLID.
- Jangan bypass router gate untuk "test cepat".
- Jangan tambah `StateProvider` (Riverpod 3 tidak ada) — pakai `Seed<T>`.
- Jangan simpan `'system'` ke `localeCodeProvider`.
- Jangan duplikat painter radius slot — pakai `SlotRect.displayRadius(s)`.
- Jangan tambah locale tanpa update `appLocales` + `languageNames`.
- Jangan aktifkan Sentry tanpa update privacy policy + Play Data safety form.
