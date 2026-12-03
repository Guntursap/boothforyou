# CATATAN — paritas skin BoothForYou vs JemBooth

Branch: `jembooth-parity`. Referensi: hasil bedah `~/jembooth-apk/`
(APK `com.anggastudio.jembooth` 1.2.6) + aplikasi asli 1.2.5 di WayDroid
(480x1080) untuk perbandingan layar.

Ruang lingkup: **hanya panel Bingkai (skin/frame)**. Skin `plain` tidak
diubah (patokan).

## 1. Inventaris

| sumber | jumlah | free |
|---|---|---|
| `assets/templates/skins.json` (skin dasar) | 16 | 4 |
| `assets/templates/skins/themes.json` (skin tema) | 77 | 18 |

- ID skin: identik dengan JemBooth (16 + 77).
- Aset `assets/templates/skins/**/*.webp`: **677 file identik byte-per-byte**
  dengan hasil ekstrak APK (md5 dicek semua). Jadi tidak ada aset yang perlu
  dipulihkan.
- Data `themes.json` sebelumnya menyimpang pada 3 skin:
  - `happy_thanksgiving`: BoothForYou menambah `slot`, `slots`,
    `slotLayouts` dan mengubah decor (kompensasi rumus ukuran lama).
    **Dikembalikan ke data asli JemBooth**; rumus ukuran lama dihapus
    sehingga tidak perlu kompensasi lagi.
  - `give_thanks`, `gather_together`: hanya penanda `isNew` (badge picker),
    tidak memengaruhi kanvas. Dibiarkan.

## 2. Yang diperbaiki

Sebelum sesi ini, semua skin tema kehilangan tiga komponen dressing:

1. **`window.shape` tidak dibaca.** Semua frame digambar sebagai rounded
   rect. Sekarang `rect`, `round`, `wavy`, `scallop`, dan `cloud` punya path
   sendiri (`lib/widgets/canvas/slot_shape.dart`), dipakai untuk band
   sekaligus clip isi foto.
   - `round`: radius ~0.14 × sisi pendek slot.
   - `cloud`: rounded rect radius ~0.10 (lihat bukti `happy_thanksgiving`).
   - `wavy`: sinus, panjang gelombang 72 unit design, amplitudo 7 unit.
   - `scallop`: busur keluar, radius `min(76 unit, sisi pendek slot/10)`,
     tinggi 0.22 × pitch.
2. **Ukuran decor dipaksa** oleh heuristik Thanksgiving
   (`0.26 × canvasH` untuk footer, cap tinggi untuk header). Itu membuat
   pumpkin/ghost/ribbon `trick_or_treat` dan kartu `pass_the_pie` jauh lebih
   besar dari aslinya. Sekarang decor digambar pada **ukuran authored ×
   skala canvas** (`decor_size.dart` dihapus).
3. **`decor.repeat` dan band lebar tidak di-tile.** Sekarang item dengan
   `repeat: true` di-tile horizontal, dan artwork header/footer yang lebarnya
   ≥ 90% lebar design (600) juga di-tile — sesuai perilaku asli pada ribbon
   `trick_or_treat` (560.5) dan band checker `pass_the_pie`/`sweet_spooky`.
   Tile dimulai dari tepi kiri canvas (fase checker cocok dengan capture
   asli).

Test penjaga: `test/slot_shape_test.dart`, `test/decor_tiles_test.dart`,
plus test dressing lama tetap lulus. `flutter analyze lib test` bersih.

## 3. Status per skin

| kelompok | jumlah | meshape | status |
|---|---|---|---|
| `rect` | 26 | rounded rect 0.066 | tidak berubah, dressing ikut perbaikan ukuran/tile decor |
| `round` | 32 | rounded rect 0.14 | diperbaiki dan dicek (`spooky_night`, `happy_thanksgiving`) |
| `scallop` | 12 | busur keluar | diperbaiki; dicek berdampingan (`pass_the_pie`) |
| `wavy` | 4 | sinus | diperbaiki; dicek berdampingan (`trick_or_treat`) |
| `cloud` | 3 | rounded rect 0.10 | `happy_thanksgiving` cocok dengan capture; 2 sisanya belum ada capture |
| skin dasar (`skins.json`) | 16 | window sederhana | tidak diubah selain jalur band yang sudah ada |

Skin yang diverifikasi visual berdampingan dengan app asli (WayDroid,
layout yang sama, screenshot dibandingkan):
`trick_or_treat`, `pass_the_pie`, `happy_thanksgiving`.

## 4. Selisih yang masih tersisa

1. **Geometri slot `collage_pile_3` perkiraan.** Posisi frame pada layout
   Pile memang sudah tercatat approximate sebelum sesi ini (slot tidak bisa
   diisi/diukur), jadi pergeseran frame di layout itu bukan akibat skin.
2. **Parameter gelombang/scallop adalah pendekatan.** Asli menghitung jumlah
   gelombang dari keliling (`SlotShapes._shapedPath`, pembagi 1400) dan
   konfigurasi per-shape yang tidak terbaca penuh dari asm. Nilai sekarang
   dipilih dari capture dan bisa beda 1–2 bump per tepi pada slot ekstrem.
3. **Radius `round` disamakan 0.14.** Asli tampak memakai radius yang
   bergantung ukuran slot; capture `spooky_night` (≈0.13–0.15) dan
   `happy_thanksgiving` (≈0.09–0.10, cloud) jadi acuan.
4. **Field yang belum dibaca** (tidak ada bukti visual, tidak ditebak):
   `stickers.placement`, `stickers.overlap`, `bands.side`,
   `slot.plusSize`, `slotLayouts`. Semua hanya muncul di data tambahan
   BoothForYou, bukan di data asli — membiarkannya sesuai data asli adalah
   perilaku paling aman.
5. **`cloud` untuk `happy_halloween`, `ghost_squad`, `party_time`** belum
   dibandingkan langsung; perilaku sekarang mengikuti satu-satunya capture
   cloud yang ada.

## 5. Tidak bisa dipulihkan

Tidak ada. Seluruh 677 aset skin ada di hasil bedahan dan identik. Tidak ada
skin yang asetnya diunduh dari server pada snapshot 2026-12-03.
