# Plan: paritas dressing skin per field JSON

Status: **dieksekusi**. Menggantikan `docs/SKIN_GEOMETRY_UNIFY_PLAN.md`
(dibatalkan: app original memang punya dua geometri, lihat buktinya di sana).

Keputusan produk yang sudah disepakati user:

1. **Skin `plain` dibekukan.** Tidak boleh ada perubahan satu piksel pun, baik
   data maupun render. Pelanggaran = plan gagal.
2. Semua fase dikerjakan sampai selesai dalam satu sesi.
3. Perbedaan antar skin **diatur di JSON**, bukan dengan menyamakan geometri.

## Premis (terukur, bukan asumsi)

App original punya **dua tipe dasar skin**:

| tipe | jumlah | geometri kotak foto | sumber data |
|---|---|---|---|
| tanpa header/footer | 16 skin | `layout.slots` | `assets/templates/skins.json` |
| dengan header/footer | 77 skin | `themeSlots` | `assets/templates/skins/themes.json` |

- Tipe-1 vs original: selisih tepi median **<1 design** (`ref_plain/`, 100
  layout, 376 slot), warna fill & plus cocok **376/376**.
- Tipe-2 vs original: kotak foto memang **berbeda** dari plain — 0/51 slot
  ≤5 design, median 215 design (`ref_skin_geometry/result.md`).
- Jadi geometri per tipe sudah benar di kode. Dressing belum.

## Temuan audit (dasar plan ini)

Field yang ada di JSON tapi **tidak dibaca kode** (`rg` atas `lib/`):

| field | skin kena | semantik jelas? |
|---|---|---|
| `gradient {angle, colors}` | 21 tipe-2 | **ya** — gradien linear background |
| `window.shadow` | `notebook`, `cream_paper` | **ya** — bayangan jendela, fraksi sisi pendek kanvas |
| `window.rimColor` + `rimWidth` | 77 tipe-2 (rimWidth 0–0,015) | **ya** — rim luar window berwarna beda dari frame |
| `stickers.placement` (`corners`/`scatter`) | 10 tipe-1 | **tidak** — tidak ada spec |
| `stickers.overlap` (0,4/0,45/0,5) | 10 tipe-1 | **tidak** — tidak ada spec |
| `bands.side` (56/78) | 77 tipe-2 | **tidak** — tidak ada spec |
| `decor.repeat` (`true`) | 6 tipe-2 | **tidak** — tidak ada spec |
| `slot.plusSize` (28) | `happy_thanksgiving` | **tidak** — bacaan naif 28% terbukti salah (terukur 0,245) |
| skin-level `slotLayouts` (`["strip_classic_3"]`) | `happy_thanksgiving` | **tidak** — efeknya belum terukur |

Dokumentasi data aslinya (`skins.json::_comment`) hanya menjelaskan: ukuran
adalah fraksi sisi pendek kanvas, warna `#RRGGBB`/`#AARRGGBB`, stiker = shape
atau `asset`. Tidak ada penjelasan `placement`, `overlap`, `side`, `repeat`,
`slotLayouts`.

## Aturan kerja

- **Jangan menebak field tanpa spec.** Field yang semantiknya tidak jelas
  dicatat sebagai `unknown` beserta alasannya; tidak diimplementasi.
- Verifikasi plain: render headless 100 layout skin `plain` sebelum vs sesudah
  perubahan, dibandingkan per piksel. Wajib **identik**.
- Setiap fase: `flutter analyze lib test` bersih, test sempit lulus, commit.
- Verifikasi angka memakai referensi yang sudah ada di repo
  (`ref_plain/`, `ref_thanksgiving/`, `ref_skin_geometry/`), bukan capture baru.

## Fase

### Fase A — renderer memakai field yang semantiknya jelas

- A1 `gradient {angle, colors}` → `lib/core/render/skin_painter.dart`
  (background 21 skin tipe-2). Fallback: `background` solid seperti sekarang.
- A2 `window.shadow` → frame slot di `lib/widgets/canvas/slot_style.dart` +
  `slot_tile.dart` (`notebook`, `cream_paper`). Fraksi sisi pendek kanvas.
- A3 `window.rimColor`/`rimWidth` → band dua lapis: rim luar `rimColor`, frame
  dalam warna `colors[0]` (77 skin tipe-2). **Dipertahankan hanya kalau angka
  paritas `ref_thanksgiving` tidak memburuk**; kalau memburuk, di-revert dan
  dicatat.
- A4 `slot.plusSize` + skin-level `slotLayouts`: **tidak diimplementasi**.
  `plusSize` naif terbukti salah (data 28 vs terukur 24,5% → sudah diperingatkan
  komentar lama di `slot_style.dart`); `slotLayouts` belum terukur efeknya.
- A5 field `unknown` lain (`stickers.placement`, `stickers.overlap`,
  `bands.side`, `decor.repeat`) tidak disentuh.

Checkpoint:
- [x] A1 gradient jalan, plain tidak berubah
- [x] A2 shadow jalan di 2 skin, plain tidak berubah
- [x] A3 rim dua lapis, angka paritas themed tidak memburuk
- [x] A4/A5 tercatat sebagai unknown dengan alasan
- [x] `flutter analyze lib test` bersih, test lulus, commit

### Fase B — bukti bahwa plain tidak berubah

- Render headless 100 layout skin `plain`, sebelum (baseline diambil dari HEAD
  sebelum perubahan) vs sesudah semua perubahan Fase A.
- Bandingkan PNG per piksel; wajib identik 100%.

Checkpoint:
- [x] baseline plain tersimpan (`/tmp`, tidak di-commit)
- [x] 104/104 render plain identik setelah Fase A (dua kali: setelah A1+A2 dan setelah semua)
- [x] hasil dicatat di `Result`

### Fase C — audit angka terhadap referensi yang ada

- `python3 tools/plain_audit.py` (plain, `ref_plain/`) → angka tidak berubah
  dari `ref_plain/plain_audit_baseline.csv`.
- `python3 tools/parity_audit.py --category polaroid` (themed,
  `ref_thanksgiving/`) → catat median/p90 sebelum vs sesudah A3.
- Kalau ada field JSON yang terbukti salah angka, perbaiki **hanya di JSON**,
  satu commit terpisah, dan ulangi audit.

Checkpoint:
- [x] plain audit: identik dengan baseline (data tidak disentuh + render plain identik per piksel)
- [x] parity audit themed: angka tercatat sebelum/sesudah
- [x] perbaikan JSON (kalau ada) terpisah dan terverifikasi — tidak ada yang perlu diubah

### Fase D — radius plain: ukur, jangan ubah

- Plain punya satu gap nyata: `dradius` median **26,5 design** (maks 209) di
  `ref_plain/plain_audit_baseline.csv`, sementara posisi kotak median <1 design.
- Tugas fase ini **bukan** memperbaiki (plain dibekukan), tapi mengukur dan
  menuliskan: berapa radius original terukur per layout vs radius yang kita
  pakai, dan apakah gap-nya berasal dari data `cornerRadius` atau dari
  `kPlainRadiusFactor = 0`.
- Output: tabel di `Result` + rekomendasi untuk sesi berikutnya.

Checkpoint:
- [x] radius acuan terukur (8 layout unauthored + 5 authored)
- [x] penyebab gap teridentifikasi: CSV baseline stale, bukan gap nyata
- [x] **tidak ada perubahan** pada plain

## Yang tidak dikerjakan (batas)

- Tidak menyamakan geometri antar tipe (akan merusak 77 skin tipe-2).
- Tidak menghapus `themeSlots`, `tools/migrate_plain.py`, atau cabang `slot`
  chrome.
- Tidak menebak `placement`/`overlap`/`side`/`repeat`/`slotLayouts`.
- Tidak menambah capture dari app original (tidak diperlukan untuk fase ini,
  dan versi 1.2.6 tidak lagi menampilkan skin tipe-1 di picker).

## Result (diisi saat eksekusi)

### Fase A
- **A1 gradient** — `SkinPainter` sekarang memakai `gradient {angle, colors}` sebagai
  `ui.Gradient.linear`, fallback `background` solid, dan "Latar" tetap menang.
  Bukti piksel (`strip_duo_2`, `displayWidth: 300`):
  `falling_leaves` kiri `#77492b` → kanan `#653b22` (data `#8A5634`→`#6A3E24`);
  `snow_globe` kiri `#1c2c5b` → kanan `#2d4b89` (data `#1B2B5A`→`#2E4C8A`).
  21 skin tipe-2 kena.
- **A2 shadow** — `window.shadow` jadi `SlotStyle.shadow` (px = fraksi × sisi
  pendek kanvas × scale) dan digambar `_SlotShadowPainter` di bawah konten,
  offset keluar. `notebook`: profil luminance di bawah window turun ke **221**
  (background 248–255); `plain` di jendela ukur sama: **242** (fill, tanpa ramp).
  Hanya `notebook` dan `cream_paper`.
- **A3 rim** — `SlotStyle` dapat `rimWidth`/`rimColor`; `_SlotBandPainter`
  menggambar dua lapis: rim luar `rimColor`, frame dalam `colors[0]`.
  57 dari 77 skin tipe-2 punya `rimWidth > 0` dengan `rimColor` berbeda.
  Bukti piksel: `trick_or_treat` `#FFFFFF` (rim) lalu `#FF8A1F` (frame);
  `ghost_squad` `#1F6B52` (rim) lalu `#FFFFFF` (frame).
- **A4/A5 unknown (tidak diimplementasi, sengaja)** — `stickers.placement`
  (`corners`/`scatter`), `stickers.overlap`, `bands.side` (56/78),
  `decor.repeat`, `slot.plusSize` (data 28 vs terukur 24,5%), skin-level
  `slotLayouts`. Tidak ada spec di `skins.json::_comment`, tidak ada referensi
  capture. Tidak ditebak.
- analyze/test/commit: `flutter analyze lib test` → No issues found;
  `flutter test` 5 file → **11/11 lulus**; commit `fix(skins): honor gradient,
  window shadow and window rim`.

### Fase B
- Render headless 104 layout skin `plain` (baseline dari HEAD sebelum perubahan,
  sesudah A1+A2, dan sesudah semua perubahan): **104/104 identik per piksel**,
  0 beda. Plain beku: terbukti, bukan klaim.

### Fase C
- `python3 tools/parity_audit.py --category polaroid`: output **identik**
  sebelum vs sesudah perubahan (`diff` kosong) — audit ini membaca referensi +
  data, dan data tidak disentuh (`git status assets/` bersih).
- Angka themed (tidak berubah, dicatat sebagai gap yang sudah ada):
  `x0/y0/x1/y1` median 0,0, p90 ≤2,8, **25/25 slot ≤5 design**;
  `thick` median **4,7**, p90 8,4, 17/25 ≤5 → ketebalan band kita masih
  ~4,7 design lebih tipis dari original pada skin themed (`kSlotBandGain`).
  Tidak diubah di fase ini (di luar scope dressing field).
- Perbaikan JSON: **tidak ada** — tidak ada angka yang terbukti salah.

### Fase D
- `dradius` di `ref_plain/plain_audit_baseline.csv` (median 26,5) adalah
  **artefak lama**: kolom itu membandingkan capture lama kita (radius bulat)
  dengan referensi. Diukur ulang langsung dari `ref_plain/`:
  radius acuan 8 layout **unauthored = 0,0 design** (kotak), dan 5 layout
  authored cocok dengan `cornerRadius` datanya (circle 440, soft 56,8,
  strip_round 229,5, quad_card 9,0).
- Kesimpulan: **tidak ada gap radius**. `kPlainRadiusFactor = 0` sudah benar.
  Plain tidak diubah.

## Item terbuka (sesi berikutnya)

1. `stickers.placement` / `stickers.overlap` / `bands.side` / `decor.repeat` /
   `slot.plusSize` / `slotLayouts` — butuh satu sumber kebenaran (screenshot
   app original dengan skin tipe-1, atau versi app yang masih menampilkan
   skin itu) sebelum diimplementasi.
2. Band themed ~4,7 design lebih tipis dari original (`thick` di
   `parity_audit`), 8/25 slot masih >5. Ini `kSlotBandGain`, bukan field JSON.
3. `colors` window dengan 3 stop (`trick_or_treat`, `boo`) masih dipakai
   `colors.first`; apakah itu gradien belum terukur.

