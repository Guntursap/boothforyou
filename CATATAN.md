# CATATAN — skin offline + damping seluruh skin bundel

Branch: `offline-skins` (dibuat dari `jembooth-parity`; `main` tidak disentuh).
Referensi: `~/jembooth-apk/` (APK 1.2.6, read-only) + app asli 1.2.5 di
WayDroid 480x1080 + `ref_thanksgiving/` (100 capture asli) + `ref_plain/`.

Ruang lingkup: **panel Bingkai saja**. Layout, filter, kamera, dan ekspor
tidak diubah. Skin `plain` tetap patokan dan tidak diubah.

## 1. Pemuatan skin dari cloud yang dihapus

Semua jalur jaringan milik katalog skin dihapus, bukan dinonaktifkan:

| Berkas | Yang dihapus |
|---|---|
| `lib/core/catalogue/catalogue_repository.dart` | import `package:http`; `loadCatalogue({catalogUrl})` yang GET `<base>templates.json` + `<base>events.json` (timeout 8 dtk) lalu merge; `mergeCatalogueById`; `catalogBaseOf` |
| `lib/core/image/image_loader.dart` | `CatalogueImageLoader` (GET aset skin/layer + cache disk `layers/<path>`); import `dart:io`, `package:http`, `path_provider` |
| `lib/core/render/sticker_layer.dart`, `lib/widgets/template_layers.dart` | map `_defaults` loader per `catalogBase`; loader kini selalu `BundledImageLoader` |
| 18 berkas UI | parameter `catalogBase` beserta perhitungan `catalogBaseOf(env.catalogUrl)` (editor, picker, home grid, preview, carousel/mini skin, canvas) |
| `lib/core/env/app_env.dart`, `.env.example` | kunci `TEMPLATE_CATALOG_URL` / field `catalogUrl` |
| `pubspec.yaml` | dependency `http` (tidak ada pemakai lain) |
| `test/catalogue_merge_test.dart` | grup `mergeCatalogueById (remote add-if-absent)` |

Hasil `loadCatalogue()` sekarang hanya `_parseBundled(...)` dari lima aset
`assets/templates/*.json`. Bukti tidak ada skin yang hilang: katalog remote
(`jembooth-apk/remote-catalog/templates.json`) hanya berisi template, **tidak
pernah berisi skin**; seluruh id skin di sana adalah id template preset yang
sudah bundled.

Skin `window.shape: "cloud"` **tetap ada** dan tetap dirender:
`happy_halloween`, `ghost_squad`, `party_time`.

## 2. Inventaris skin bundel

| sumber | jumlah |
|---|---|
| `assets/templates/skins/themes.json` | 77 |
| `assets/templates/skins.json` | 16 |
| id dipakai bersama (`cherry_picnic`, `kawung`, `mega_mendung`) | −3 |
| **tile skin unik** | **90** |
| aset `assets/templates/skins/**/*.webp` | 677 |

Koreksi rencana awal: jumlah tile adalah **90**, bukan 93 (16 + 77 − 3 id
ganda). Test `test/offline_skin_network_test.dart` mengunci angka ini
(104 template, 90 skin, 20 filter, 4 event).

## 3. Verifikasi yang dijalankan

1. `flutter analyze lib test` → `No issues found!`
2. `flutter test test/offline_skin_network_test.dart test/catalogue_merge_test.dart
   test/skin_matrix_test.dart test/decor_tiles_test.dart test/slot_shape_test.dart
   test/slot_style_test.dart test/skin_dressing_test.dart test/home_screen_test.dart`
   → lulus. `skin_matrix_test.dart` memeriksa 90 skin × 10 layout:
   - setiap path di `resolveStickerAssets` ada di bundel (tidak ada webp hilang),
   - tiap slot bertema punya `frameBand > 0` dan tidak > 30% sisi pendek slot,
   - path `rect/round/wavy/scallop/cloud` menutup slot dan tidak keluar lebih
     dari amplitudo yang diizinkan (sampel kurva, bukan control-point hull),
   - band mini (`thumbnail`) ≥ 8 unit design,
   - decor `repeat`/lebar menutup `[0, canvasW]` tanpa celah,
   - `SkinPainter.paint` untuk semua skin × layout tidak melempar error.
3. Bukti visual: `test/skin_capture_test.dart` merender **900 PNG**
   (90 skin × 10 layout) lewat `MATRIX_OUT`; seluruhnya valid dan tanpa
   exception paint. Lembar kontak tiap layout dibandingkan dengan
   `ref_thanksgiving/` (`duo`, `01_editor`, `tall_trio`, `strip_twin_8`,
   `double_trio`, `tilted_trio`, `bubble_duo`, `wide_trio`).
   Perintah: `MATRIX_OUT=/tmp/skinmat flutter test test/skin_capture_test.dart`.
4. `python3 tools/parity_audit.py --category strip` (happy_thanksgiving,
   23 layout, 92 slot): delta tepi x0/x1 median **0.0**, y0/y1 median **0.0–0.2**
   unit design; 92/92 slot ≤5 unit di x0/x1.
5. Uji offline di WayDroid: airplane mode aktif (`airplane_mode_on=1`), app
   dibuka, panel Bingkai menampilkan seluruh grup skin dengan decor termuat
   (`preview/offline/off3.png`), digeser sampai ujung katalog
   (`preview/offline/off5.png`), `adb logcat -d | grep -icE
   'SocketException|CatalogueImageLoader|HttpException|Failed host lookup'`
   → **0**. Airplane mode dimatikan setelah uji.
6. Cek perangkat dengan build final: Ghost Squad (cloud) tampil utuh di Duo
   (frame, decor, pill tanggal), tanpa klip.

## 4. Cacat yang ditemukan dan diperbaiki sesi ini

1. **`y2k_baby` gagal total saat paint.** Gradient-nya 5 warna tanpa
   `stops`, `ui.Gradient.linear` melempar
   `ArgumentError: "colors" must have length 2 if "colorStops" is omitted`
   sehingga latar tidak tergambar (kanvas tampak kosong/putih). Stops kini
   disintesis merata di `skin_painter.dart`; dijaga test paint di
   `skin_matrix_test.dart`.
2. **Fase tile decor salah.** `placeDecorTiles` selalu mulai `x = 0`, jadi
   artwork lebar dipotong di tepi kanan bila fase authored bukan 0, dan item
   ber-`left` negatif hilang. Sekarang fase mengikuti `base.rect.left` dan
   tile pertama menjulur ke kiri bila perlu (`test/decor_tiles_test.dart`
   mengunci cakupan `[0, canvasW]` tanpa celah).
3. **Gelombang `wavy` over-sample di slot pendek/landscape** (ratusan titik
   per tepi untuk amplitudo 7 unit). Sampel dibatasi 24 per tepi
   (`slot_shape.dart`).
4. **Band tipis hilang di mini Bingkai.** `thankful` (3.5), `film_roll` (3.5),
   `little_moments` (2.6) punya band < 0.5 px saat kanvas 600 design
   dirender ke 70 px. Di `slot_style.dart`, mode `thumbnail` menaikkan
   `frameBand` ke minimal 8 unit design (≈0.9 px) — hanya mini; kanvas
   editor/ekspor tidak berubah.
5. **`TemplateCanvas` sekarang meneruskan `loader`** ke `SkinBackground`,
   `TemplateLayers`, dan `StickerLayer` (sub-widget sudah punya parameter ini).
   Dipakai harness capture untuk memuat aset lebih dulu; tanpa itu codec
   gambar menggantung di lingkungan test.

## 5. Status per skin × layout

Kolom = layout uji: Duo (`strip_duo_2`), Classic Strip (`strip_classic_3`),
Tall Trio (`strip_portrait_3`), strip panjang 8/6 (`strip_twin_8`,
`strip_double_6`), miring (`strip_tilt_3`), Duo bulat (`strip_duo_round_2`),
landscape (`landscape_strip_3`), grid (`grid_pair_2`), polaroid
(`polaroid_1`). `OK` = lolos pemeriksaan otomatis di bagian 3 dan tidak
menunjukkan cacat pada lembar kontak.

| skin | bentuk | strip_duo_2 | strip_classic_3 | strip_portrait_3 | strip_twin_8 | strip_double_6 | strip_tilt_3 | strip_duo_round_2 | landscape_strip_3 | grid_pair_2 | polaroid_1 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `trick_or_treat` | wavy | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `boo` | scallop | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `happy_halloween` | cloud | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `spooky_night` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `sweet_spooky` | scallop | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `halloween_party` | wavy | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `ghost_squad` | cloud | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `witchy_vibes` | scallop | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `happy_thanksgiving` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `give_thanks` | scallop | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `gather_together` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `harvest_time` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `grateful` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `turkey_day` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `friendsgiving` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `gobble_gobble` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `thankful` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `falling_leaves` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `pass_the_pie` | scallop | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `cozy_crew` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `merry_christmas` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `ugly_sweater` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `dear_santa` | scallop | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `nice_list` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `gingerbread_house` | scallop | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `snow_globe` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `deck_the_halls` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `wrapped_up` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `cookies_for_santa` | scallop | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `mistletoe` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `sleigh_ride` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `movie_night` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `happy_new_year` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `cheers` | scallop | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `countdown` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `disco_night` | wavy | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `resolutions` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `party_ticket` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `ball_drop` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `midnight_kiss` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `spring_bloom` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `cherry_blossom` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `april_showers` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `hello_spring` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `butterfly_garden` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `rainbow_days` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `sunny_days` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `beach_day` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `two_scoops` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `tropical_vibes` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `one_in_a_melon` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `summer_nights` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `hello_fall` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `sweater_weather` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `apple_picking` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `pumpkin_spice` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `forest_walk` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `golden_hour` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `snow_day` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `cozy_cocoa` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `frosty_friends` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `cabin_days` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `chill_vibes` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `first_frost` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `polka_day` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `dear_diary` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `seoul_days` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `cherry_picnic` | scallop | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `film_roll` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `y2k_baby` | wavy | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `starry_night` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `candy_shop` | scallop | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `party_time` | cloud | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `little_moments` | rect | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `garden_bloom` | scallop | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `mega_mendung` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `kawung` | round | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `plain` | border | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `soft_dots` | border | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `notebook` | border | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `seoul_pastel` | border | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `film` | film | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `y2k_sparkle` | border | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `midnight_stars` | border | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `candy_stripe` | border | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `confetti_party` | border | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `cream_paper` | border | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `mint_garden` | border | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `halloween` | border | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |
| `jack_o_lantern` | border | OK | OK | OK | OK | OK | OK | OK | OK | OK | OK |

## 6. Cacat / batasan yang tersisa

1. **Bentuk `cloud` = rounded rect radius 0.10.** Tidak ada capture asli
   untuk `happy_halloween`, `ghost_squad`, `party_time`; satu-satunya
   capture cloud (`happy_thanksgiving`) berbentuk rounded rect lebar.
   Bila app asli ternyata memakai bump, perlu capture baru.
2. **Parameter `wavy`/`scallop` adalah pendekatan** (panjang gelombang 72,
   amplitudo 7, bump 76/batas sisi-pendek/10, apex 0.22). Bisa beda 1–2 bump
   per tepi pada slot ekstrem.
3. **Tebal band**: audit mengukur selisih median 4.5 unit design terhadap
   capture 480×1080 (kuantisasi ±2.5 unit/px + pembacaan ring). Posisi tepi
   akurat (≤2 unit); tebal band tidak diubah karena rumus
   `(window.width + rimWidth) × slotShort + 1` sudah divalidasi pada capture
   1280 px (`ref_colour_panel/README.md`).
4. **`stickers.placement`, `stickers.overlap`, `bands.side`, `slot.plusSize`,
   `slotLayouts`** tetap tidak dibaca (tidak ada bukti visual).
5. **Geometri `collage_pile_3`** tetap perkiraan seperti sebelum sesi ini
   (masalah data layout, bukan skin).
6. `film`/`film_roll` memakai band film yang digambar painter; di layout
   pendek band bawah bisa tertutup pill tanggal — sama seperti perilaku
   sebelum sesi ini.

## 7. Tidak bisa dipulihkan

Tidak ada. Seluruh 677 aset skin ada di bundel dan tidak ada skin yang
bergantung pada server.
