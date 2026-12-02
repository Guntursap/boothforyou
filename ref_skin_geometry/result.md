# Fase 0 — bukti geometri slot app original (plain vs skin header/footer)

Tanggal: 2026-12-02
Device: Waydroid `192.168.240.112:5555` (lineage_waydroid_x86_64), Android user 0
App original: `com.anggastudio.jembooth` (v? build di device), bukan app repo ini.

## Keputusan (baris 0.5 plan)

**BERHENTI sebelum Fase 1.** Plan menyatakan hipotesis "|delta| ≤ 5 design di
semua slot" — itu **salah**. App original memang menggeser dan mengecilkan
kotak foto pada skin header/footer (`bands`), sistematis, jauh di atas 5 design.

Angka: **0 dari 51 slot** (22 layout berpasangan) yang `max|delta| ≤ 5` design.
Median `max|delta|` per slot = **+215.3 design** (min 65.8, max 611.1).

Pola (median semua slot berpasangan): `dx0 +41.9`, `dy0 +149.8`,
`dx1 −47.6`, `dy1 −49.7` — kotak foto di-inset di kiri/kanan, digeser turun
(judul skin + dekor memakan ruang atas) dan ditinggikan/dipendekkan sesuai isi
band. Ini bukan noise pengukuran: `themeSlots` di katalog kita terbukti
mereproduksi geometri themed original dalam **≤ 4.8 design** untuk layout
2-slot yang bersih.

## Bukti bahwa pengukuran valid

`themeSlots` di `assets/templates/templates.json` (transkripsi geometri themed
original) vs rect band yang diukur dari capture original:

| layout | slot | max dev `themeSlots` vs terukur |
|---|---|---|
| grid_pair_2 | 0,1 | 2.4 design |
| grid_square_pair_2 | 0,1 | 4.8 design |
| polaroid_side_2 | 0,1 | 2.4 design |

Median seluruh layout berpasangan: 4.8 design. Jadi pipeline pengukuran
(fill mask untuk plain, cream-ring mask untuk themed) akurat, dan data
`themeSlots` kita memang benar — bukan data salah yang perlu dibuang.

## Delta plain → themed, layout 2 slot bersih (design units)

| layout | slot | dx0 | dy0 | dx1 | dy1 | max\|d\| |
|---|---|---|---|---|---|---|
| grid_pair_2 | 0 | +60.6 | +198.4 | −60.6 | −34.4 | 198.4 |
| grid_pair_2 | 1 | +60.6 | −43.9 | −60.6 | −277.8 | 277.8 |
| grid_square_pair_2 | 0 | +53.2 | +149.8 | −53.2 | −27.5 | 149.8 |
| grid_square_pair_2 | 1 | +53.2 | −36.9 | −53.2 | −215.3 | 215.3 |
| polaroid_side_2 | 0 | +1.1 | +65.8 | +0.1 | +41.3 | 65.8 |
| polaroid_side_2 | 1 | +44.4 | +65.8 | −1.1 | +41.3 | 65.8 |

Seluruh 51 slot, kolom lengkap: `rects.csv` (kolom `dx0..dy1`, `max_abs_delta`,
`theme_slots_dev`).

## Capture yang dipakai

Capture original di repo ini, bukan capture baru:

- plain: `ref_plain/layouts/<id>.png` (1080×2400, slot kosong `#F2F2F2` di kartu putih)
- themed (Happy Thanksgiving): `ref_thanksgiving/<id>.png` (480×1080, ring cream `#F5E8D5` di kartu maroon)

Salinan pasangan yang dipakai:

- `ref_skin_geometry/grid_pair_2/plain.png`, `.../theme.png`
- `ref_skin_geometry/strip_duo_2/plain.png`

## Yang tidak bisa diambil live (dan sebabnya)

Capture baru dari app original untuk `strip_duo_2` bertema dan untuk skin
**normal** (`Soft Dots`) tidak bisa dibuat di device ini:

1. Tab `Layout` dan `Bingkai` terkunci sampai ada foto di layout (app menampilkan
   "Pilih dulu salah satu foto di layout."); tapping tidak mengganti tab.
2. Menambah foto lewat "Dari galeri" membuat app **crash**:
   ```
   E AndroidRuntime: FATAL EXCEPTION: pool-2-thread-1
   E AndroidRuntime: Process: com.anggastudio.jembooth, PID: 4227
   E AndroidRuntime: java.lang.NullPointerException
   ```
   (documentsui PickActivity → app mati, balik ke launcher). Dua percobaan, dua
   kali crash.

Karena itu bukti memakai capture original yang sudah ada di repo. Untuk skin
**normal** tidak ada capture original sama sekali; tidak diperlukan untuk
keputusan ini karena skin normal di kode kita sudah memakai `layout.slots`
(tidak ada `bands`), jadi tidak ada yang berubah di sana.

## Konsekuensi bila plan tetap dilanjutkan

Menyamakan geometri berarti skin `bands` menggambar kotak foto di posisi
`slots` (plain). Pada `grid_pair_2` itu berarti kotak foto naik 198 design
**menimpa judul "Happy Thanksgiving" dan dekor turkey/daun**, dan slot kedua
turun 278 design melewati area yang di original dipakai footer. Itu regresi
visual yang nyata, bukan penyederhanaan. Plan butuh revisi keputusan produk
sebelum Fase 1 dijalankan.
