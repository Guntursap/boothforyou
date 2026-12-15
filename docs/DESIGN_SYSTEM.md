# DESIGN_SYSTEM.md — BoothForYou

Diekstrak dari `lib/core/theme/app_theme.dart` + `app_tokens.dart`.
Warna = `ColorScheme`, angka = `AppTokens`. Jangan hardcode di widget.

## Token angka (`AppTokens`)

```dart
radiusCard = 16.0
pad = 20.0
```

### Tabel token (`lib/core/theme/app_tokens.dart`)

| Token | Nilai | Dipakai untuk |
|-------|-------|---------------|
| `fontTitle` | 26.0 | Judul halaman (Home) |
| `fontSection` | 16.0 | Judul sheet/dialog |
| `fontBody` | 15.0 | Label utama baris/kategori |
| `fontMeta` | 13.0 | Subjudul/metadata |
| `fontMicro` | 12.0 | Caption kecil |
| `gapS` | 4.0 | Jarak rapat ikon-teks |
| `gap` | 8.0 | Jarak standar |
| `gapL` | 16.0 | Jarak antar bagian |
| `motionFast` | 120 ms | Hover/tekan, crossfade tool |
| `motionBase` | 200 ms | Tinggi panel, crossfade carousel |
| `motionSlow` | 320 ms | Stagger grid Home |

### API widget animasi

- `PressScale({Widget child, double scale = 0.97})`
  — mengecilkan isi saat ditekan lewat `Listener` + `AnimatedScale`,
  tanpa merebut tap dari `InkWell` di dalamnya. Contoh:
  ```dart
  PressScale(child: InkWell(onTap: open, child: card))
  ```
- `SpecialBadge({required bool locked})`
  — lingkaran 18 dp: `Icons.lock` saat terkunci, `Icons.favorite` putih di
  merah `#E64650` saat terbuka. `Semantics(label: tr(context,'specialSkin'))`.

Lainnya (dari `app_theme.dart`, jangan ubah tanpa update file ini):
button tinggi 60, font 19 bold, radius 16, full-width
(`minimumSize: Size(double.infinity, 60)`).
BottomSheet: background `surfaceContainer`, radius atas 24.
Chip: background `surfaceContainer`, selected `surfaceContainerHighest`,
border `outline`, bentuk stadium.

## Warna

| Role | Dark (default, historic) | Light |
|------|--------------------------|-------|
| `primary` | `#F0A35E` | `#C2410C` |
| `onPrimary` | `#2A1A08` | `#FFFFFF` |
| `surface` | `#101214` | `#F6F3EE` |
| `onSurface` | `#FFFFFF` | `#1A1718` |
| `surfaceContainer` | `#1C2023` | `#FFFFFF` |
| `surfaceContainerHighest` | `#3A2A1C` | `#F3E3D3` |
| `onSurfaceVariant` | `#9AA0A6` | `#6B6F76` |
| `outline` | `#2A2E33` | `#E0DAD8` |

`themeModeProvider`: `'system'`/`'light'`/`'dark'`, default `'dark'`.
`MaterialApp.router`: `theme` + `darkTheme` dari `buildAppTheme()`,
`themeMode` dari provider. AppBar: background `surface`, `centerTitle: false`.

## Komponen standar

- **Primary action**: `FilledButton` theme default (jangan style manual).
  Label bold 19, tinggi 60. Contoh: "Proyek baru", "Ekspor".
- **FAB**: `FloatingActionButton`, background `primary`. Dipakai di home
  (`Icons.add` → `/new`).
- **Chip**: `Chip` theme default untuk pilihan format/ukuran/filter.
- **Sheet**: `showModalBottomSheet` default theme (radius 24 otomatis).
  Dipakai: `export_sheet.dart`, panel editor.
- **Judul halaman**: `TextStyle(fontSize: 26, fontWeight: bold,
  color: onSurface)` (lihat `home_screen.dart`). Padding halaman 20.
- **Ikon settings**: `Icons.settings_outlined`, warna `onSurface`.
- **Editor**: chrome (app bar, tool rail, tile panel, chip, switch) ikut
  `colorScheme` — `surfaceContainer` untuk bar/tile, `primary` untuk aksen
  aktif, `onSurfaceVariant` untuk ikon pasif. Editor ikut tema terang/gelap.
- **Onboarding pager (`/welcome`)**: ikut tema — latar `surface`, headline
  `onSurface` + aksen `primary`, subteks `onSurfaceVariant`, tombol
  `primary`/`onPrimary`, dots `primary` + `onSurface` 20%.
- **Splash (`/splash`)**: ikut tema — latar gradient `surface` →
  `surfaceContainerHighest`, wordmark `onSurface`, strip mini `primary` +
  lubang `surface`, logo `assets/brand/boothforyou_logo_mark.webp` (mark
  transparan). Jangan pakai `boothforyou_logo.webp` (opaque, berlatar navy).
- **Capture/booth (`/booth`)**: viewfinder dan review sengaja tetap gelap
  (`Colors.black` + overlay putih) di kedua tema — kontras untuk pratinjau
  foto, bukan permukaan app.
- **Onboarding**: hanya lewat `ColorScheme`. `EditorialTokens` sekarang isi
  angka saja (`pad`, `colMax`).

## Canvas / strip (bukan Material standar)

- Aspek selalu `canvasH / canvasW` dari `LayoutTemplate`. Widget terima
  `width`, tinggi = `width * canvasH / canvasW`. Jangan `MediaQuery`.
- Radius slot: `SlotRect.displayRadius(scale)` — radius ≥ setengah sisi
  pendek = lingkaran/oval. Satu-satunya implementasi ada di
  `StripThumb` (`lib/widgets/strip_thumb.dart`); jangan hitung manual.
- Thumb (`StripThumb`, `mode` schematic vs dressed): skematik = kertas
  putih, slot abu `#9AA0A6`, caption = bar abu 60% lebar. Doc-comment
  di file untuk param (`catalogBase`, `loader` opsional).
- Caption tanggal: `CaptionDef.resolve(now)` → `"27 NOV 2026"`
  (uppercase + bulan Inggris 3 huruf). Override warna via `captionColor`,
  background via `backgroundOverride` (panel Bingkai, session-only).

## Foto / filter

- Grading: uniform `lut_filter.frag` urutan `PhotoAdjust.uniforms`
  (intensity 0..1, lalu brightness/contrast/saturation/warmth/vignette/
  grain -1..1, uSeed 0). Cap render foto 2048px sisi panjang.
- Gagal shader/asset → fallback foto polos. Jangan crash, jangan blank.

## Aturan tambah komponen baru

1. Token baru masuk `AppTokens`/`app_theme.dart` dulu, bukan di widget.
2. Tulis di file ini: tabel warna/token bila nambah + API (param
   wajib/opsional + contoh ≤10 baris).
3. Ikut Reusability contract di `AGENTS.md` (pure props, mode pasif, `width`
   dari luar).
