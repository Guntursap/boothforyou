# Plan: paritas skin BoothForYou terhadap JemBooth (Play 1.2.5/1.2.6)

Branch: `jembooth-parity`. Ruang lingkup **hanya panel Bingkai** (skin/frame).
Tidak menyentuh layout, filter, kamera, export, atau panel editor lain.
Skin `plain` dibekukan: patokan, tidak boleh berubah.

## 1. Bahan referensi

- `~/jembooth-apk/LAPORAN.md` (hasil bedah APK `com.anggastudio.jembooth` 1.2.6).
- `~/jembooth-apk/extracted/base/assets/flutter_assets/assets/templates/`
  — `skins.json`, `skins/themes.json`, `skins/themes/<id>/*.webp`.
- Aplikasi asli terpasang di WayDroid `192.168.240.112:5555` (v1.2.5,
  480x1080) untuk perbandingan layar berdampingan.

## 2. Daftar skin

| sumber | jumlah | free | catatan |
|---|---|---|---|
| `skins.json` (skin dasar, tanpa band) | 16 | 4 | Plain, Soft Dots, Notebook, Jack-o'-Lantern + 12 Pro |
| `skins/themes.json` (skin tema, ber-band) | 77 | 18 | halloween 8, thanksgiving 12, christmas 12, newyear 8, spring 6, summer 6, fall 6, winter 6, photobox 10, cute 1, batik 2 |

## 3. Kondisi BoothForYou saat ini (terukur)

- ID skin: **identik** (16 + 77, tanpa selisih).
- Aset: 677 file webp **identik byte-per-byte** (md5 seluruh folder).
- Data JSON: `skins.json` identik; `themes.json` beda pada 3 skin:
  - `happy_thanksgiving`: B menambah `slot`, `slots`, `slotLayouts`, decor
    sparkle tambahan (hasil kerja paritas).
  - `give_thanks`, `gather_together`: B menambah `isNew` (badge picker).
- Picker: B menampilkan temas dulu lalu skin dasar (sama seperti Play);
  Play 1.2.5 hanya menampilkan Plain + 77 skin tema di carousel yang terlihat.
- Render yang sudah ada: background/gradient, pattern (dots/grid/stripes/
  gingham/checker/tile), plate + outline, film frame, window per-slot
  (shape/colors multi-stop/rim/shadow), decor (posisi + die-cut), sticker
  shape/asset, caption pill, geometri `themeSlots` terukur.

## 4. Gap yang tersisa (dasar pekerjaan)

| field JSON | skin kena | status kode | aksi |
|---|---|---|---|
| `decor[].repeat` | 5 skin: `trick_or_treat`, `sweet_spooky`, `halloween_party`, `pass_the_pie` (2 item), `seoul_days` | **tidak dibaca** — hanya digambar sekali | implementasi tile horizontal, ukur dari capture asli |
| `slot.plusSize` | `happy_thanksgiving` | tidak dibaca (pakai konstanta) | ukur dulu, baru putuskan |
| `slotLayouts` / `slots` | `happy_thanksgiving` | `slotLayouts` tidak dibaca | data tambahan B, bukan field asli; jangan diubah tanpa bukti |
| `stickers.placement` / `overlap` | 10 skin dasar | tidak dibaca; tafsir naif sudah terbukti salah | **tidak bisa dipulihkan** — picker asli tidak menampilkan skin dasar |
| `bands.side` | 77 skin tema | tidak dibaca (geometri sudah dari `themeSlots` terukur) | tidak diubah |

## 5. Urutan kerja

1. **Fase 0 — bukti.** Ambil capture skin ber-`repeat` dari app asli
   (`trick_or_treat`) dan dari preview kita pada layout yang sama.
2. **Fase 1 — `decor.repeat`.** Tulis ulang penempatan sebagai tile
   horizontal mengikuti lebar canvas dan pitch aset; jangan mengubah item
   non-repeat. Tambah test piksel/geometri kecil.
3. **Fase 2 — verifikasi berdampingan.** Bandingkan beberapa skin lintas
   musim (halloween, thanksgiving, christmas, newyear, photobox) di WayDroid
   melawan app asli; perbaiki selisih yang terlihat.
4. **Fase 3 — catat.** `CATATAN.md` berisi status per skin, selisih tersisa,
   dan daftar "tidak bisa dipulihkan".
5. Jalankan `flutter analyze lib test` dan test skin yang relevan di akhir.

## 6. Batasan

- Tidak menebak field tanpa bukti capture; kalau aset/field tidak ada di hasil
  bedahan, catat "tidak bisa dipulihkan".
- Tidak mengubah `plain`, `assets/templates/templates.json`, atau panel lain.
- Tidak login/unggah apa pun.

## 7. Hasil yang diharapkan

Semua skin (kecuali `plain`) memakai dressing yang sama dengan JemBooth untuk
field yang bisa dibuktikan, plus `CATATAN.md` berisi status tiap skin.

## 8. Hasil eksekusi

- Data: `happy_thanksgiving` dikembalikan ke entri asli JemBooth; sisanya
  identik.
- `window.shape` diimplementasi: `rect`, `round`, `wavy`, `scallop`, `cloud`
  (`lib/widgets/canvas/slot_shape.dart`), dipakai band + clip.
- Ukuran decor kembali ke authored × skala canvas; heuristik
  `responsiveDecorSize` dihapus (`decor_size.dart` dihapus).
- `decor.repeat` + artwork band lebar di-tile horizontal
  (`placeDecorTiles`).
- Verifikasi berdampingan di WayDroid: `trick_or_treat`,
  `pass_the_pie` (layout Pile) dan `happy_thanksgiving` (layout Polaroid)
  terhadap app asli 1.2.5.
- Test baru: `test/slot_shape_test.dart`, `test/decor_tiles_test.dart`.
- Status lengkap + selisih tersisa: lihat `CATATAN.md`.
