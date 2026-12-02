# Dressing parity 2 — ketebalan band themed, `window.colors` multi-stop

Lanjutan dari `docs/SKIN_DRESSING_PARITY_PLAN.md`. Fase A-D di dokumen itu
menutup `gradient`, `window.shadow`, `window.rimColor`/`rimWidth`. Sisa gap yang
dicatat di "Item terbuka" nomor 2 dan 3 adalah band themed yang lebih tipis dari
original (`kSlotBandGain`) dan `window.colors` 3 stop yang hanya dipakai
`colors.first`. Dokumen ini menutup keduanya dengan angka, dan mencatat field
yang **tidak** bisa diverifikasi supaya tidak ditebak.

## Result

### 1. `tools/band_thickness.py` + baseline

Tool baru: mengukur tebal band di keempat tepi tiap slot (sampel 25/50/75% per
tepi, median), dalam unit design, skala `ky` dari `plain_audit._card_bbox`.
Mask cream dibuat berbobot (bukan ambang keras) karena pada capture 480 px satu
piksel = 2,58 design; ambang keras membulatkan setiap bacaan ke kelipatan
2,58 design. `--mask bg` dipakai untuk capture kita sendiri: 5 skin themed
memakai `colors` bergradasi sehingga mask warna cream hanya menangkap rim putih.

Tiga mask: `cream` (referensi Thanksgiving), `rim` (garis `rimColor` solid di
tepi luar band, lalu dikali `(width + rimWidth) / rimWidth`), `band` (segala
yang bukan warna body kanvas, diambil dari dalam slot kosong) dan `bg` (warna
`background` skin). `--frame card` memakai `plain_audit._card_bbox` untuk
capture referensi; `--frame canvas` memakai `canvas_bbox.frame_rect` untuk
capture kita sendiri — `_card_bbox` membuang 60 baris atas, dan pada capture
1080x2400 kanvas mulai di atas baris 60 sehingga semua y bergeser ~7 px.

`tools/band_thickness_baseline.csv` (di-commit) berisi 81 slot dari
`ref_thanksgiving/`, kolom `layout,slot,thick_design,slot_short,win_width`.

Fit terhadap 81 bacaan, skin `happy_thanksgiving` (`rimWidth 0`):

| rumus | bias | median \|err\| |
|---|---|---|
| A `window.width * slotShort + 1` | **+0,25** | **0,63** |
| B `(window.width + rimWidth) * slotShort * 1,25 + 1` | −0,96 | 1,02 |

A menang pada agregat. Gate Langkah 1 (capture 640 px
`ref_skin_geometry/decor_zorder/editor_merry_christmas.png`, layout
`strip_classic_3`, slot 0): terukur **3,61 design** → ≤4,5 → **pakai A**.
Angka plan menyebut 4,07 untuk slot yang sama, jadi keputusan gate sama.

Bacaan per slot pada capture itu tersebar 3,61 / 8,32 / 6,81 design: dekor di
atas frame dan foto yang terang membuat bacaan satu slot bising ±2 design.
Karena itu gate memakai slot 0 dan agregat 81 slot, bukan rata-rata per layout.

### 2. Band = `(window.width + window.rimWidth) * slotShort + 1`

`lib/widgets/canvas/slot_style.dart`: `kSlotBandGain` dihapus; `frameWidth`
sekarang `((winW + rimW) * slotShort + 1.0) * scale`. Pembagian rim/frame
(`rimWidth = frameWidth * rimW / (winW + rimW)`) tidak berubah rasio.
`slot_tile.dart` tidak disentuh: band tetap digambar di dalam tepi rect, dan
clip konten tetap `radius - band`.

### 3. `window.colors` multi-stop

`SlotStyle.frameStops` diisi saat skin themed punya >1 `window.colors` (5 skin:
`trick_or_treat`, `boo`, `friendsgiving`, `rainbow_days`, `party_time`).
`_SlotBandPainter` menggambar bagian frame sebagai 8 ring konsentris yang
diinterpolasi melintang ketebalan band (stop pertama di tepi luar, terakhir di
tepi dalam); rim tetap warna solid `rimColor`. `drawRRect` hanya bisa satu
warna, dan `Gradient.linear` akan berjalan searah satu sumbu — bukan melintang
band — pada setiap tepi, jadi ring dipakai, bukan shader.

**Tidak terverifikasi terhadap app original**: semua capture referensi
satu-warna. Aturan ini dari data (`colors` 3 stop, simetris `A,B,A`) dan dikunci
test, bukan dari pengamatan visual original. Test
`test/skin_dressing_test.dart` "multi-stop window colours grade across the band"
menolak band yang hanya dicat `colors.first`: piksel di tengah ketebalan band
harus keluar dari garis campuran `stop pertama ↔ rim putih`.

### 4. Verifikasi di device (Waydroid, 1080x2400)

20 layout strip bertema, skin `trick_or_treat`, `wm size 1080x2400`:

```
PREVIEW_SKIN=trick_or_treat PREVIEW_OURS=preview/strip_themed \
  python3 tools/capture_plain_app.py --force --layouts <20 layout strip>
python3 tools/band_thickness.py --dir preview/strip_themed \
  --skin trick_or_treat --mask bg
```

`capture_plain_app.py` sebelumnya memaksa `PREVIEW_SKIN=plain`; sekarang
meneruskan `PREVIEW_SKIN` dari environment (default `plain`).

Hasil (20 layout, 78-82 slot terbaca dari 88):

| mask | median `thick_ukur` | median A | median B | median \|err A\| | median \|err B\| |
|---|---|---|---|---|---|
| `band` | **12,41** | 11,75 | 14,44 | **0,92** | 1,94 |
| `rim` | 10,12 | 11,76 | 14,44 | 1,57 | 4,26 |

Kriteria lulus pada `--mask band`: median `|thick_ukur − thick_A|` = **0,92 ≤
1,0** dan median `thick_ukur` **12,41 < 14,44** (median B). `--mask rim` tidak
lolos 1,0 karena galat satu sisi: ambang putih membuang baris AA di batas
rim/frame (galat −8% pada rim, dikali 3 saat diturunkan ke band) — estimator
kedua ini dipakai sebagai pembanding arah galat, bukan penentu.

Resolusi device 1080x2400 memberi 1,21 px per unit design, jadi batas noise satu
piksel ≈ 0,8 design; dua estimator dengan bias berlawanan (`band` +0,66,
`rim` −1,6) mengapit A dan keduanya jauh dari B (B −3 design dari A). Tidak ada
rollback Langkah 2.

Profil satu tepi slot `strip_classic_3` slot 1 (px, dari tepi rect ke dalam):
rim putih 5 px, frame bergradasi 13 px, body kuning. Total 18,7 px = 15,4
design = A. Gradien terbukti di device: piksel tengah band = `#FFD666`, stop
tengah `trick_or_treat`, bukan `colors.first` `#FF8A1F`.

### 5. Audit dressing (`parity_audit.py`)

`mapped_slots` (dipakai `parity_audit`) hanya membaca `templates.json`
(`themeSlots`) dan `themes.json`, tidak pernah lebar band, jadi outputnya
**identik** sebelum dan sesudah Langkah 2-3. Dijalankan untuk membuktikan tidak
ada regresi geometri:

| kategori | x0 | y0 | x1 | y1 |
|---|---|---|---|---|
| polaroid | 25/25 | 25/25 | 25/25 | 25/25 |
| strip | 92/92 | 90/92 | 92/92 | 91/92 |

Dua deviasi `y0`/`y1` di `strip` sudah ada sebelum perubahan ini
(`strip_double_6` −3,3; `strip_round_3` −3,1) dan bukan akibat band.
Kolom `thick` **tidak** dipakai: pada jalur `source == "frames"` nilainya
dihitung `min(...) * 0.0 + 0` alias placeholder 0, sehingga `thick` hanya
mengukur sisi kita sendiri, bukan selisih terhadap original.

### 6. Test

- `test/slot_style_test.dart` "themed skins keep their measured band": assertion
  numerik `frameBand == (winW + rimW) * slotShort + 1` (0,01) untuk
  `happy_thanksgiving` (`rimWidth 0`) dan `trick_or_treat` (ber-rim), plus porsi
  rim.
- `test/skin_dressing_test.dart` "multi-stop window colours grade across the
  band": lihat bagian 3.
- `test/skin_dressing_test.dart` "window.rimColor ..." dirender pada
  `displayWidth: 600` (sebelumnya 300): setelah band jadi 0,8x lebih tipis, rim
  1,86 px di 300 px tidak punya satu piksel opaque, jadi warnanya tidak pernah
  terbaca utuh. Perilaku yang diuji tidak berubah.

### 7. `plain` beku

Baseline diambil dari HEAD sebelum Langkah 2 (stash), sesudah semua langkah
diulang: **104 layout, beda 0 piksel**.

### 8. Terblokir — tidak diimplementasi

`stickers.placement`, `stickers.overlap`, `decor.repeat`, `slot.plusSize`, dan
skin-level `slotLayouts` **tidak dibaca** oleh kode dan tetap begitu. Alasan:
app original v1.2.6 tidak menampilkan skin tipe-1 (picker hanya Plain + skin
themed, impor foto crash), jadi tidak ada capture referensi; dan dua tafsir naif
sudah terbukti salah — `slot.plusSize` 28% terukur 24,5% di original, dan
`placement` stiker adalah satu-satunya jalur yang tersisa tanpa bukti. Tidak ada
kode yang ditulis untuk kelima field ini.

## Verifikasi

Dari root repo:

1. `flutter analyze lib test` → `No issues found!`
2. `flutter test test/slot_style_test.dart test/skin_dressing_test.dart
   test/slot_crop_persist_test.dart test/slot_tap_test.dart
   test/preview_screen_test.dart` → semua lulus.
3. `python3 tools/band_thickness.py` → agregat A median 0,63 < B 1,02 (tabel
   bagian 1). Gate slot 0 capture merry_christmas: 3,61 design.
4. Langkah 4 device (1080x2400, `trick_or_treat`):
   `python3 tools/band_thickness.py --dir preview/strip_themed
   --skin trick_or_treat --mask band` → median `|err A|` 0,92, median ukur
   12,41 < median B 14,44.
   Referensi `plain/` tidak di-commit (`preview/` diabaikan git), angkanya ada
   di tabel bagian 4.
5. `python3 tools/parity_audit.py --category polaroid` / `--category strip` →
   tabel bagian 5.
6. `plain: 104 layout, beda 0`.
