# Panel Bingkai — spec terukur dari app original

Sumber: `com.anggastudio.jembooth` **v1.2.5** (versionCode 24) di Waydroid
480×1080, density 180 (1 dp = 1,125 px) — capture sRGB, angka di bawah persis.
Versi **v1.2.6** di HP 1280×2772 (density 520) menambah ring hijau juga di
chip terpilih, selebihnya sama. File di sini salinan capture.

| file | isi |
|---|---|
| `panel_v125_default.png` | panel Bingkai penuh, proyek layout 3 kartu miring |
| `tiles_zoom_v125.png` | crop carousel 3× |
| `latar_zoom_v125.png` | crop baris Latar 3× |
| `date_zoom_v125.png` | crop baris Warna tanggal + pill preview 3× |
| `canvas_v125_latar_override.png` | kanvas: Latar ungu dipakai, 3 slot kosong |
| `panel_v125_halloween_tiles.png` | carousel setelah digeser (skin Halloween) |
| `bingkai_*.png`, `latar_*.png`, `tiles_zoom.png` | capture lama 480 (sebelum sesi ini) |

## Carousel skin

Item = **tile** berisi render mini layout aktif dengan skin itu, contain
(aspek dijaga), plus label 1 baris:

| bagian | ukuran terukur (dp) | warna |
|---|---|---|
| tile (kotak luar) | 74 × 92–93, radius ~8–10 | `#090708` |
| padding tile | 2 semua sisi | — |
| isi (canvas mini) | 70 × 88, radius ~7 | skin |
| gap antar tile | 10–11 | panel `#141112` |
| label | font ~13, 1 baris, gap ~8 di bawah tile | `#6B6364`; aktif `#4FB37A` |
| ring tile aktif | 2, di luar kotak tile, radius ~10 | `#4FB37A` |
| badge NEW | lingkaran ~18 di pojok kanan-atas, ikut keluar tile | `#E64650` + bintang hitam |

Isi mini (dibaca dari piksel, bukan tebakan):

- Layout = layout proyek saat itu; ganti layout → tile ikut berubah.
- **Frames slot digambar** (window colour solid), **isi slot digambar**,
  **tanpa plus**, **tanpa pill tanggal**, **tanpa border seleksi**.
- Mini **selalu** memakai warna default skin: override `Latar` di kanvas
  tidak ikut ke tile (kanvas ungu, tile tetap merah — `panel_v125_default.png`
  vs `canvas_v125_latar_override.png`).
- Isi slot kosong di mini = **putih 16% di atas body** (bukan 8% seperti
  kanvas):
  - `ugly_sweater` #B3202C → **#BF444E** (putih 16% = #BF444E)
  - `merry_christmas` #1E5B3A → **#42755A** (putih 16% = #42755A)
  - `trick_or_treat` #3B1F6E → **#5A4385** (putih 16% = #5A4385; plate
    kuning #FFD666 16% akan #5A3C6D — bukan)
  - `boo` #1E3AA0 → **#425AAF** (putih 16% = #425AAF)
  - `plain` (tanpa plate): **#DEDEDE**, bukan #F2F2F2 seperti kanvas.
- Kanvas (bukan mini) isi slot kosong = **putih 7% di atas body**:
  #B794F6 → #BC9BF7, #B3202C → #B8303B.

## Dua baris warna

Keduanya **list horizontal yang digeser** (bukan Row tetap), chip bulat tanpa
border, jarak antar chip 52 pitch, padding kiri ~16:

- chip 36 lingkaran; chip yang sedang dipakai = ring hijau `#4FB37A` 2 +
  centang putih.
- label section `#6B6364` (~14–15), padding kiri ~16–24.
- baris Warna tanggal punya pill preview di kanan: bg `plate.color`
  (mis. `#F6EBD9`), teks warna tanggal terpakai, uppercase + letter-spacing,
  tinggi ~23, radius penuh, inset kanan ~20.

### Latar — 24 chip

Chip 1 = `skin.background`, lalu 23 tetap:

```
#FFD666 #FF9F43 #FF8FB8 #E63E7A #B794F6 #7FB4F0 #7ED9C4 #9BE15D
#C8102E #6E3C1E #1F6B52 #1E3AA0 #3B1F6E #1E1433 #2A2526 #0E0C0D
#FFFFFF #FDFBF9 #F4EBDD #F6E8EC #E7F0F4 #DCEFE8 #F2ECD9
```

### Warna tanggal — 10 chip

Chip 1 = `skin.accent`, lalu 9 tetap:

```
#1A1718 #F2ECEA #B3232F #C2415C #D98324 #256B57 #2F5D8C #6B4A8F #F0D68A
```

Memilih swatch = body kanvas persis warna itu (solid, tanpa alpha); band slot
tetap `window.colors`, pattern/dekor tetap. Memilih chip 1 = kembali ke default.

## Status di app ini

Sudah diterapkan: tile 74×92 (padding 2 `#090708`, ring `#4FB37A` di luar),
mini contain tanpa caption/override dengan isi slot putih 16% (`plain`
`#DEDEDE`), palette 23+1 (Latar) dan 9+1 (Tanggal) sebagai list geser pitch
52, penanda terpakai ring hijau + centang putih, pill preview ber-bg plate.
Penjaga: `test/skin_picker_preview_test.dart`, `test/slot_style_test.dart`,
`test/editor_controller_test.dart`.
