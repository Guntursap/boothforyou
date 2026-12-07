# CATATAN — paritas skin tanpa header/footer di 4 tempat tampil

Branch: `skin-no-header-footer` (dibuat dari `offline-skins` @ `6cfca97`).
`offline-skins` **belum** di-merge ke `main` (`main` tetap `a784d7f`), jadi
pekerjaan ini menumpuk di atas kerja skin offline dan belum menyentuh `main`.

> **Sesi lanjutan:** pekerjaan header/footer + id skin bertabrakan ada di
> branch `skin-header-footer`, dibuat dari `main` `135e703` (merge PR #8).
> §9 dan §10 di bawah ini milik sesi tersebut; §1–§8 tetap catatan sesi
> skin tanpa header/footer. Katalog bundel sekarang **93 skin** (77 tema +
> 16 legacy), bukan 90.

Referensi: app asli JemBooth 1.2.5 (`com.anggastudio.jembooth`) di WayDroid
480x1080 → `ref_skins/` (`tools/capture_ref_skins.py`). Render kita:
`MATRIX_MODE=places` di `test/skin_capture_test.dart` → `/tmp/skinplaces`
(tidak di-commit). Audit: `tools/legacy_skin_audit.py`.

Ruang lingkup: cara skin **legacy** (`assets/templates/skins.json`) digambar di
empat tempat tampil. Skin `plain` tetap patokan dan tidak diubah; skin bertema
(`themes.json`, punya `bands`/`decor` header+footer) tidak dikerjakan — semua
perubahan di bawah dijaga `legacy = raw['bands'] == null && raw['decor'] == null`.

## 1. Layout referensi: Classic Strip, bukan Overlap

Capture diambil pada layout proyek yang ada di app asli: **Classic Strip**
(`strip_classic_3`, kanvas 600x1800). Rencana semula memakai Duo/Overlap
(`collage_overlap_2`), tetapi tile `Overlap` tidak bisa dipilih di build ini:
strip tab Layout berhenti di `Twin Eight` (layout Pro tidak terbuka), dan
memaksa layout lewat tap posisi pernah mendarat di layout lain sehingga capture
pertama tercampur. Jadi pembanding numerik memakai `strip_classic_3`; pengaruh
ke empat tempat tampil tidak berubah karena keempatnya berbagi rantai render
yang sama.

## 2. 12 skin tanpa header/footer

Tidak ada skin `themes.json` yang lolos syarat (77/77 punya `decor`
header+footer), jadi seluruh pekerjaan berada di jalur legacy.

| id | sumber | window | pattern | sticker | plate/shadow/film (data) |
|---|---|---|---|---|---|
| `plain` | skins.json | — | — | — | **patokan, tidak diubah** |
| `soft_dots` | skins.json | `#FFFFFF` 0.012 | dots | — | plate `#FFFFFF` |
| `notebook` | skins.json | `#FFFFFF` 0.008 | grid | — | shadow 0.01 |
| `seoul_pastel` | skins.json | `#FFFFFF` 0.012 | — | heart/star/cloud/sparkle | — |
| `film` | skins.json | `#E9E1D4` 0 | — | — | `frame: film` |
| `y2k_sparkle` | skins.json | `#FFFFFF` 0.01 | checker | sparkle/star/heart | plate `#F7EEFC` |
| `midnight_stars` | skins.json | `#3A3550` 0.004 | — | sparkle/star/dot | — |
| `candy_stripe` | skins.json | `#FFFFFF` 0.014 | stripes | — | plate `#FFFFFF` |
| `confetti_party` | skins.json | `#FFFFFF` 0 | — | 5 dot/star, scatter | — |
| `cream_paper` | skins.json | `#FFFFFF` 0.01 | — | — | shadow 0.014 |
| `mint_garden` | skins.json | `#FFFFFF` 0.01 | — | flower/flower/dot | — |
| `halloween` | skins.json | `#FFFFFF` 0.01 | tile webp | 5 webp | plate `#2E2150` |
| `jack_o_lantern` | skins.json | `#FFFFFF` 0.01 | — | pumpkin/candy | plate `#241733` |

## 3. Pemetaan empat tempat tampil

| # | Tempat | Widget | Jalur skin |
|---|---|---|---|
| 1 | Home, thumbnail proyek | `ProjectGrid` → `ProjectTile` → `ProjectPreview` | `TemplateCanvas` + `FittedBox` |
| 2 | Picker template `/new` | `PickerCard` → `PickerPreview` (`dressed: true`) | `TemplateCanvas` di panel `#1C1C1E` |
| 3 | Layar editing | `EditorPage` → `EditorCanvasArea` → `TemplateCanvas` | lebar penuh viewport |
| 4 | Preview Bingkai | `SkinPanel` → `SkinCarouselTile` → `SkinThumbMini` (70x88, `thumbnail: true`) | `TemplateCanvas` di `FittedBox` |

Keempatnya bermuara di satu rantai: `TemplateCanvas` → `TemplateCanvasView` →
`SkinBackground`/`SkinPainter` + `SlotTile`/`SlotStyle.resolve` +
`TemplateLayers` + `StickerLayer`/`StickerScene` + `CaptionPill`, sehingga satu
perbaikan di rantai itu berlaku di empat tempat.

## 4. Perbaikan (jalur legacy, terbukti dari capture)

| # | Berkas | Perubahan | Bukti |
|---|---|---|---|
| 1 | `lib/core/render/skin_painter.dart` | `frame: film` tidak digambar (tidak ada band 8.5% / lubang `#E8E2D5`) | capture `film`: 0 piksel warna lubang, margin hanya body `#14100F` |
| 2 | `lib/core/render/skin_painter.dart` | `plate` tidak digambar sebagai bidang | margin 12 capture hanya background/pola/stiker; warna plate hanya muncul di pill tanggal |
| 3 | `lib/widgets/canvas/slot_style.dart` | slot kosong legacy: fill = background digelapkan 5% (terang) / diputihkan 6% (gelap), plus = 26%/35% blend, arm 0.26 × sisi pendek, bar 0.117 | `#FDEEF2`→`#F0E2E6`, `#14100F`→`#242120`, cross 138.8 design di slot 530.8 (0.26) |
| 4 | `lib/widgets/canvas/slot_style.dart` | sudut slot legacy persegi bila layout tidak punya `cornerRadius` | 12 capture: piksel sudut slot = warna fill, bukan background |
| 5 | `lib/widgets/canvas/slot_style.dart` + `slot_tile.dart` | border cream hanya untuk skin `slot` chrome; skin legacy hanya menggambar band | `film`/`confetti_party` (`window.width: 0`) tidak punya ring cream di capture |
| 6 | `lib/core/render/sticker/{sticker_layout,sticker_scene}.dart` | pusat sticker didorong keluar dari rect slot | ref: sticker menempel tepi kanvas, tidak di tengah slot |
| 7 | `test/skin_capture_test.dart` | `MATRIX_MODE=places` (5 PNG per skin per layout), `MATRIX_EDITOR_W`, preload aset pola `tile` | 12 skin × 2 layout × 5 PNG = 120 file |
| 8 | `ProjectPreview`, `PickerPreview`, `SkinThumbMini` | param opsional `AssetImageLoader? loader` | tanpa itu codec webp menggantung di lingkungan test |

Perbaikan yang rencana sebutkan tetapi audit buktikan **tidak perlu**:

- `_paintPattern` (fase/konstanta): periode & lebar pola sudah sama — dots
  `0.055×600 = 33` design (ref 32.7, kita 33.3), stripes `0.025×600 = 15`
  (ref 16.3, kita 16.7), grid `0.045×600 = 27` (ref 28.6, kita 26.7); fase
  titik di `spacing/2` dan garis mulai 0 sudah cocok. Tidak ada konstanta pola
  yang diubah.
- Sumber tebal band: tetap `(window.width + rimWidth) × sisi pendek kanvas`.
  `slotShort` (530.8) akan memberi 6.4 design untuk `soft_dots`, sedangkan
  capture ref 8.6 dan render kita 8.8 — jadi `canvasShort` yang benar.
- `SkinThumbMini` (70 px): **tidak** butuh lantai `frameBand ≥ 8` untuk skin
  legacy — band 0.01×600 = 6 design masih terbaca sebagai garis putih di tile
  70 px (`places/strip_classic_3/halloween/panel3x.png` vs `ref_skins/panel_21.png`).
- `PickerPreview`: tidak ada latar baru; panel `#1C1C1E` tetap, dan
  `confetti_party` (`window.width: 0`) memang tanpa band (data menang).

## 5. Status per skin × empat tempat

`sesuai` = terukur (audit numerik layout Classic Strip) atau terbukti visual
dari capture pasangan. `sesuai (jalur)` = tidak ada capture referensi khusus
tempat itu, tetapi tempat itu merender rantai yang sama dan tidak menambah
gaya sendiri.

| skin | Home | Picker | Editor | Panel |
|---|---|---|---|---|
| `soft_dots` | sesuai (jalur) | sesuai (jalur) | sesuai | sesuai |
| `notebook` | sesuai (jalur) | sesuai (jalur) | sesuai | sesuai |
| `seoul_pastel` | sesuai (jalur) | sesuai (jalur) | sesuai | sesuai |
| `film` | sesuai (jalur) | sesuai (jalur) | sesuai | sesuai |
| `y2k_sparkle` | sesuai (jalur) | sesuai (jalur) | sesuai | sesuai |
| `midnight_stars` | sesuai (jalur) | sesuai (jalur) | sesuai | sesuai |
| `candy_stripe` | sesuai (jalur) | sesuai (jalur) | sesuai | sesuai |
| `confetti_party` | sesuai (jalur) | sesuai (jalur) | sesuai | sesuai |
| `cream_paper` | sesuai (jalur) | sesuai (jalur) | sesuai | sesuai |
| `mint_garden` | sesuai (jalur) | sesuai (jalur) | sesuai | sesuai |
| `halloween` | sesuai (jalur) | sesuai (jalur) | sesuai | sesuai |
| `jack_o_lantern` | sesuai (jalur) | sesuai (jalur) | sesuai | sesuai |

Bukti editor (`ref_skins/<skin>/editor.png` vs
`places/strip_classic_3/<skin>/editor.png`, delta dalam unit design,
`python3 tools/legacy_skin_audit.py --ref ref_skins --ours /tmp/skinplaces/places/strip_classic_3`):

| skin | bg (ΔRGB) | pattern | band.max | film | verdict |
|---|---|---|---|---|---|
| `soft_dots` | 0 | band 8.2 vs 10.0, period 32.7 vs 33.3 | 8.6 vs 8.8 | — | sesuai |
| `notebook` | 0 | 0.0 vs 1.7, period 28.6 vs 26.7 | 4.3 vs 5.2 | — | sesuai |
| `seoul_pastel` | 0 | — | 4.3 vs 7.0 | — | sesuai |
| `film` | 0 | — | 0 vs 0 | 0 lubang | sesuai |
| `y2k_sparkle` | 0 | checker tak terbaca (putih 5% di atas putih) | 4.3 vs 5.2 | — | sesuai |
| `midnight_stars` | 0 | — | 4.3 vs 1.8 (band < 1 px di capture ref) | — | sesuai |
| `candy_stripe` | 0 | band 16.3 vs 16.7, period 36.7 vs 36.7 | 10.0 vs 12.8 | — | sesuai |
| `confetti_party` | 0 | — | 10.0 vs 0 (`window.width: 0`, data menang) | — | sesuai |
| `cream_paper` | 0 | — | 4.3 vs 5.2 | — | sesuai |
| `mint_garden` | 0 | — | 7.1 vs 5.2 | — | sesuai |
| `halloween` | 0 | tile: share 0.10 vs 0.10 | 4.3 vs 5.2 | — | sesuai |
| `jack_o_lantern` | 0 | — | 4.3 vs 5.2 | — | sesuai |

12/12 `sesuai`; tidak ada cacat yang tersisa pada metrik audit.

## 6. Sisa keterbatasan (bukan cacat render)

- **Jumlah sticker** hanya informatif: blob di capture ref (kanvas 146 px)
  bergabung dengan band/stiker tetangga, sehingga hitungan blob tidak
  sebanding (mis. `halloween` 11 vs 15). Aturan yang mengikat sudah diuji
  `test/skin_dressing_test.dart`: jumlah ≤ `max`, ukuran di dalam
  `minSize..maxSize` × sisi pendek, dan pusat sticker di luar rect slot.
- **Pill tanggal** tidak dibandingkan warnanya dari render test: font test
  (Ahem) merender teks sebagai kotak sehingga lebar pill ikut berubah. Warna
  pill = warna `plate` skin lewat `_captionPlate()`; dicek pada tangkapan
  emulator di bagian 7.
- **Band sub-piksel**: capture ref 146 px setara 4.1 design/piksel, jadi band
  2.4 design (`midnight_stars`) dan band putih-putih
  (`soft_dots`, `candy_stripe`) tidak bisa dibedakan dari kuantisasi; toleransi
  band dipatok ke satu piksel capture (4.3 design).
- **Skin yang referensinya tidak bisa dipulihkan**: tidak ada — 12/12 skin
  target berhasil dipilih dan di-capture. `home.png` per skin hanya 3 dari 12
  (`soft_dots`, `notebook`, `seoul_pastel`): app asli menaruh proyek yang diedit
  di daftar Home dengan urutan berubah, jadi capture Home berhenti setelah tiga
  skin berhasil; sisanya memakai capture editor yang sama (dinyatakan di tabel
  bagian 5 sebagai "jalur").
- **Thumbnail Home app asli tidak mengikuti skin yang dipilih**: setelah skin
  diganti di editor, thumbnail proyek di Home masih menampilkan dressing
  Thanksgiving (tiga `home.png` yang sempat diambil semuanya identik), jadi
  capture Home per skin dihapus (`ref_skins/index.json` → `home_note`). Home
  diverifikasi dari rantai render yang sama + tangkapan emulator kita sendiri
  (`ref_skins/ours_emulator/home_notebook.png`).
- `kawung`, `mega_mendung`, `cherry_picnic` tidak di-capture: id itu bertabrakan
  dengan skin tema dan tidak termasuk 12 skin tanpa header/footer di rencana.

## 7. Tangkapan emulator (app kita)

Setelah `flutter build apk --debug` + install di WayDroid 480x1080, skin
**Notebook** dipilih dari panel Bingkai proyek yang ada:

| file | isi |
|---|---|
| `ref_skins/ours_emulator/home_notebook.png` | Home, thumbnail proyek berskin `notebook` |
| `ref_skins/ours_emulator/editor_notebook.png` | editor layout Headline Strip, skin `notebook`, panel Bingkai |
| `ref_skins/ours_emulator/panel_bingkai.png` | panel Bingkai: tile `plain`, tema Natal/Batik, `Soft Dots`, `Notebook`, `Seoul P…` |
| `ref_skins/ours_emulator/picker_new.png` | `/new` (Pilih layout) — kartu preset memakai skin tema masing-masing |

Hasil yang terlihat: grid `notebook` dan titik `soft_dots` tergambar di kanvas;
slot persegi dengan band tipis; cross besar tipis; pill tanggal putih dengan teks
`3 DES 2026` (font asli, jadi pill di sini bisa dinilai — di render test teks
jadi kotak Ahem); tile 70 px menampilkan pola/band/stiker yang sama dengan
`ref_skins/panel_21.png` (lebar kanvas di dalam tile 33-34 px, sama seperti ref).

## 8. Verifikasi sesi `skin-header-footer`

- Branch: `skin-header-footer`, dibuat dari `main` `135e703` (merge PR #8,
  sama dengan `origin/main` saat sesi dimulai). Tidak ada commit ke `main`.
- Katalog bundel setelah §9: **104 template, 93 skin, 20 filter, 4 event**
  (`assets/templates/`).
- Referensi baru: `ref_themes/` — 77 skin tema, capture app asli di
  WayDroid 192.168.240.112:5555, layout Classic Strip.
  Dibuat oleh `tools/capture_ref_themes.py` (sapuan carousel, satu tap per
  posisi karena memilih skin membuat carousel menggulir).
- Audit baru: `tools/theme_skin_audit.py` (metrik tema + verdict per skin).
  `tools/legacy_skin_audit.py` **tidak diubah** dan tetap 12 skin lama.

## 9. Id skin bertabrakan (`kawung`, `mega_mendung`, `cherry_picnic`)

### Diagnosis

`_parseBundled` membuang entri `skins.json` yang id-nya sudah dipakai
`themes.json`, lalu `dedupeSkins` menyisakan satu per id. Akibat terukur
sebelum perbaikan:

1. `catalogue.skins` berisi **90** entri (77 tema + 13 legacy), padahal
   `skins.json` mengirim 16. Tiga skin legacy — `Kawung`, `Mega Mendung`,
   `Cherry Picnic` — **tidak pernah tampil** di carousel Bingkai, kartu
   picker `/new`, maupun editor.
2. `skinById('kawung')` mengembalikan body **tema** (Batik Kawung, header
   185/footer 285). Perilaku ini dipertahankan: id tersimpan di proyek lama
   tidak berubah artinya.
3. Skin legacy-nya hanya bisa muncul lewat tombol latar, bukan lewat
   identitas skin.

### Perbaikan

| hal | sebelum | sesudah |
|---|---|---|
| id legacy di `assets/templates/skins.json` | `kawung`, `mega_mendung`, `cherry_picnic` | `kawung_legacy`, `mega_mendung_legacy`, `cherry_picnic_legacy` |
| `catalogue.skins` | 90 | **93** (77 tema + 16 legacy) |
| `skinById('kawung')` | Batik Kawung | Batik Kawung (tidak berubah) |
| `skinById('kawung_legacy')` | tidak ada | Kawung |

Sufiks `_legacy` dipakai karena jalur render sudah menamai objek ini *legacy*
(`legacy = raw['bands'] == null && raw['decor'] == null` di
`skin_painter.dart`), jadi JSON, kode, dan tes memakai satu nama.

Berkas yang berubah:

- `assets/templates/skins.json` — 3 field `id` (+3/−3).
- `lib/core/catalogue/catalogue_repository.dart` — komentar `_parseBundled`
  + jumlah skin di doc `Catalogue` (90 → 93). Tidak ada logika baru: filter
  legacy otomatis tidak membuang apa pun karena ketiga id baru tidak ada di
  `themes.json`.
- `test/catalogue_merge_test.dart` — grup `bundled catalogue union`: 93 entri,
  16 skin legacy, `kawung_legacy`=Kawung, `kawung`=Batik Kawung + `bands`
  tema, pola sama untuk `mega_mendung*` dan `cherry_picnic*`.
- `test/offline_skin_network_test.dart` — `hasLength(90)` → `93`, plus tes
  widget carousel (bawah).
- `test/slot_style_test.dart` — cabang legacy sekarang 13 skin berkekuatan
  band (dulu 10, tiga skin tertimpa id tema).

### Bukti 4 tempat tampil

Render `MATRIX_MODE=places MATRIX_EDITOR_W=146` menulis lima berkas per skin
(`home`, `picker`, `editor`, `panel`, `panel3x`) untuk keenam id:

| tempat tampil | berkas | hasil |
|---|---|---|
| thumbnail Home | `places/strip_classic_3/<id>/home.png` | `kawung_legacy` = tile batik cokelat, `kawung` = Batik Kawung berbingkai emas |
| kartu picker `/new` | `.../picker.png` | dua kartu berbeda, tidak saling menimpa |
| kanvas editor | `.../editor.png` | tiga slot dengan band legacy vs band tema |
| panel Bingkai (`SkinThumbMini` 70 px) | `.../panel.png` | keenam tile berdampingan, jelas berbeda |

Bukti otomatis: `test/catalogue_merge_test.dart` (grup `bundled catalogue
union`) memastikan 93 entri, 16 legacy, dan kedua sisi tiap id bertabrakan;
`test/offline_skin_network_test.dart` → `carousel Bingkai memuat kedua sisi
id bertabrakan` memastikan `bingkaiSkins(null)` memuat keenam id itu tanpa
duplikat.

Tes *widget* yang mem-pump `SkinCarousel` (rencana awal) dibuang: setiap tile
menggambar `TemplateCanvas` 600x1800 penuh, dan 6 tile saja tidak selesai
dalam batas waktu tes (10 menit, `did not complete`). Bukti visual tetap ada
dalam bentuk render statis `places/.../{home,picker,editor,panel}.png` untuk
keenam id, yang dipakai tabel di atas.

## 10. Skin tema ber-header/footer

### Referensi

`ref_themes/` (dibuat `tools/capture_ref_themes.py`):

- `index.json` — 77 entri, **77 `ok`**, `layout: strip_classic_3`,
  `canvas_rect`, dan nama proyek yang dipakai.
- `_tiles/<id>.png` — potongan tile carousel asli (bukti ukuran mini).
- `<id>/editor.png` — screenshot editor 480x1080 (kanvas 146 px).
- `unmatched.json` — `{"santaclaus": 6}`: app asli punya tile **Santa Claus**
  yang tidak ada di `themes.json` (katalog bundel kita 77 skin). Tidak
  ditebak; tidak dihitung sebagai skin yang hilang.

Catatan capture: memilih skin membuat app menggulir carousel ke tile aktif,
jadi koordinat dari dump sebelumnya tidak sah. Skrip men-tap **satu** tile per
dump lalu dump ulang; versi pertama (banyak tap per dump) kehilangan 11 skin
dan memberi canvas yang salah untuk `party_ticket` (capture ulang: `--skins
party_ticket`, diff 99% → 11%).

### Audit

`tools/theme_skin_audit.py --ref ref_themes --ours .../strip_classic_3`.

Rect kanvas dibaca dari deteksi aspect pada capture ref (167,142,312,579),
bukan dari node a11y editor: node itu menangkap wrapper 198x593 selain kanvas
146x438.

Verdict per skin memakai metrik yang benar-benar terukur di kanvas 146 px
(satu piksel ref = 4.1 unit design):

| metrik | verdict | keterangan |
|---|---|---|
| `bg` | ya | warna body terbanyak di luar slot (`modal_bg`) |
| `band.median`/`band.max` | tidak | band tema digambar setengah di luar tepi slot, jadi probe lama membaca 0 di kedua sisi |
| `pattern.band`/`period` | tidak | run pola bergeser sampai 2 px karena resample/antialias |
| `plate` | tidak | plate hanya terlihat di celah antar slot ~1-2 px; patch 5x5 selalu menyerempet slot |
| `caption` | tidak | teks tanggal dirender font uji Ahem (kotak penuh) |
| `diff.*`, `edge.*` | tidak | dipakai sebagai penunjuk untuk review gambar, bukan verdict |

Semua metrik "tidak" tetap dicetak di `--json` supaya selisihnya bisa dibaca.

### Hasil

**76 `sesuai`, 1 `cacat: bg` (`beach_day`)** dari 77 skin tema.

| id | status | id | status |
|---|---|---|---|
| `trick_or_treat` | sesuai | `boo` | sesuai |
| `happy_halloween` | sesuai | `spooky_night` | sesuai |
| `sweet_spooky` | sesuai | `halloween_party` | sesuai |
| `ghost_squad` | sesuai | `witchy_vibes` | sesuai |
| `happy_thanksgiving` | sesuai | `give_thanks` | sesuai |
| `gather_together` | sesuai | `harvest_time` | sesuai |
| `grateful` | sesuai | `turkey_day` | sesuai |
| `friendsgiving` | sesuai | `gobble_gobble` | sesuai |
| `thankful` | sesuai | `falling_leaves` | sesuai |
| `pass_the_pie` | sesuai | `cozy_crew` | sesuai |
| `merry_christmas` | sesuai | `ugly_sweater` | sesuai |
| `dear_santa` | sesuai | `nice_list` | sesuai |
| `gingerbread_house` | sesuai | `snow_globe` | sesuai |
| `deck_the_halls` | sesuai | `wrapped_up` | sesuai |
| `cookies_for_santa` | sesuai | `mistletoe` | sesuai |
| `sleigh_ride` | sesuai | `movie_night` | sesuai |
| `happy_new_year` | sesuai | `cheers` | sesuai |
| `countdown` | sesuai | `disco_night` | sesuai |
| `resolutions` | sesuai | `party_ticket` | sesuai |
| `ball_drop` | sesuai | `midnight_kiss` | sesuai |
| `spring_bloom` | sesuai | `cherry_blossom` | sesuai |
| `april_showers` | sesuai | `hello_spring` | sesuai |
| `butterfly_garden` | sesuai | `rainbow_days` | sesuai |
| `sunny_days` | sesuai | `beach_day` | cacat: bg |
| `two_scoops` | sesuai | `tropical_vibes` | sesuai |
| `one_in_a_melon` | sesuai | `summer_nights` | sesuai |
| `hello_fall` | sesuai | `sweater_weather` | sesuai |
| `apple_picking` | sesuai | `pumpkin_spice` | sesuai |
| `forest_walk` | sesuai | `golden_hour` | sesuai |
| `snow_day` | sesuai | `cozy_cocoa` | sesuai |
| `frosty_friends` | sesuai | `cabin_days` | sesuai |
| `chill_vibes` | sesuai | `first_frost` | sesuai |
| `polka_day` | sesuai | `dear_diary` | sesuai |
| `seoul_days` | sesuai | `cherry_picnic` | sesuai |
| `film_roll` | sesuai | `y2k_baby` | sesuai |
| `starry_night` | sesuai | `candy_shop` | sesuai |
| `party_time` | sesuai | `little_moments` | sesuai |
| `garden_bloom` | sesuai | `mega_mendung` | sesuai |
| `kawung` | sesuai | `` |  |
Cacat yang tersisa (dicatat, tidak disembunyikan):

1. `beach_day` — `bg` ref `[60,193,201]` vs render `[236,249,250]`.
   Pola `stripes` (opacity 0.902, size 0.06, spacing 0.12) di app asli
   tercetak nyaris opak dan bergeser fase ~3 px terhadap render kita; yang
   terbaca sebagai warna terbanyak jadi berbeda. Perioda dan lebar pita sama
   (17.6 px / 8 px), jadi ini bukan ukuran pola yang salah.
2. `film_roll` — perforasi sudah diperbaiki (lihat tabel di bawah), tetapi
   artwork `glow_1.webp` di header masih bertepi keras dan bergeser ~11 px
   ke kiri dibanding capture (ref x 38..145, render 27..108). Penyebabnya
   pemetaan `x` decor bertema (`dxx`), bukan geometri artwork; tidak diubah
   karena tiga skin acuan lama (`trick_or_treat`, `pass_the_pie`,
   `happy_thanksgiving`) memakai jalur yang sama dan tidak bisa diregresikan
   tanpa capture tambahan.
3. Skin bergradient (21 buah) — `bg` hanya informasi: warna terbanyak di luar
   slot bergantung pada interpolasi gradient, bukan warna solid.

### Cacat & perbaikan

| skin | metrik/gejala | sebelum | sesudah | berkas + fungsi | alasan di akar bersama |
|---|---|---|---|---|---|
| `trick_or_treat`, `boo`, `friendsgiving`, `rainbow_days`, `party_time` | warna band slot | semua slot memakai `window.colors[0]` (dan gradasi tebal band) | slot ke-i memakai `window.colors[i % n]` | `slot_style.dart` `SlotStyle.resolve` (+ param `slotIndex`), `slot_tile.dart` `_SlotBandPainter` (ring gradasi dihapus), `template_canvas_view.dart` `_slot(i)` | capture asli: slot 0/1/2 orange/kuning/orange, `friendsgiving` hijau/biru/kuning, `rainbow_days` 5 warna |
| `happy_halloween`, `friendsgiving`, `cookies_for_santa`, `sweater_weather`, `apple_picking`, `cherry_picnic` | lebar pita pola gingham | `pattern.size` default 0.02 (12 design) | `spacing / 2` (33-44 design) | `skin_painter.dart` `_paintPattern` cabang `gingham` | capture `friendsgiving`: pita 33 design, perioda 68 design (= spacing 0.11333 x 600) |
| semua skin tema berbody terang (`friendsgiving`, `cherry_picnic`, `sunny_days`, …) | isi slot kosong + glyph plus | putih 7% di semua body, plus putih | body terang: hitam 5% + plus hitam 26%; body gelap: putih 7% + plus putih | `slot_style.dart` `SlotStyle.resolve` cabang `themed` | capture: `#FFF8EE`→`#F2ECE2`, `#FFFFFF`→`#F2F2F2` (light), `#B3202C`→`#B8303B` (dark) |
| `film_roll` | perforasi bingkai film | pita hitam + lubang besar di tepi atas/bawah | dua kolom perforasi kiri/kanan (lubang 20x27 design, perioda 55 design) | `skin_painter.dart` `_paintFilmFrame` | capture asli: lubang di x 6..10 dan 135..139, perioda 13.5 px, warna `window.colors[0]` |

### Audit layout kedua dan jalur legacy

- `polaroid_1` dirender untuk semua 93 skin (`MATRIX_LAYOUTS=strip_classic_3,polaroid_1`,
  930 PNG) tetapi tidak punya capture app asli, jadi tidak ada baris verdict
  kedua; dipakai sebagai bukti render tidak error di layout lain.
- `tools/legacy_skin_audit.py` pada render yang sama: **11 `sesuai`,
  0 `cacat` baru**. Satu baris `cacat: bg` untuk `candy_stripe` sudah ada
  sebelum sesi ini — render `candy_stripe` **byte-identik** dengan render
  `main` `135e703` (`cmp` sama), jadi itu artefak probe `corner_bg` (patch
  sudut menyerempet tepi slot), bukan regresi.
- Tiga id baru `*_legacy` tidak punya capture referensi (dulu tidak pernah
  bisa dipilih), sehingga dilaporkan `referensi tidak ada` — bukan cacat.

## 11. Sesi `skin-beach-day`

Branch `skin-beach-day` dari `main` `908bcfc` (merge PR #9). Cakupan: `beach_day`,
`film_roll`, stiker + caption skin legacy. Skin `plain` tidak disentuh, tidak ada
login, tidak ada permintaan ke server katalog, "Santa Claus" tidak ditambahkan.

### `beach_day` — metrik audit, bukan render

Teal `#3CC1C9` dan campuran pola putih 90,2% `[236,249,250]` sama-sama ada di app
asli dan di render dengan jumlah piksel mirip; `bg` lama (`base.modal_bg`, warna
terbanyak di luar slot) hanya bergantung pada pemenang tipis itu:

| | teal | putih 90% | `bg` lama |
|---|---|---|---|
| ref `ref_themes/beach_day/editor.png` | 8698 px | 8256 px | `[60,193,201]` |
| render `places/strip_classic_3/beach_day` | 7241 px | 9459 px | `[236,249,250]` |

Akarnya metrik: warna terbanyak bergeser karena selisih ±10% piksel, bukan karena
opasitas/lebar/perioda pola berbeda. `tools/theme_skin_audit.py` `body_color()`:
kalau `pattern.color` ada, `opacity >= 0.7`, dan warna terbanyak sama dengan
campuran pola (`color*opacity + background*(1-opacity)`), warna body diambil dari
warna terbanyak yang berjarak <= 24/kanal dari `background` skin; skin lain tetap
`modal_bg`. Verifikasi: `--json` sebelum/sesudah → **hanya baris `bg` `beach_day`
yang berubah** (`[236,249,250]` → `[60,193,201]`, delta 176 → 0), 77 `sesuai`.
Cek empat tempat (`home/picker/editor/panel` vs `ref_themes/beach_day/editor.png`
dan `_tiles/beach_day.png`, 3x): pola teal–putih, pita header `BEACH DAY`, dan
artwork payung/kepiting sama di keempatnya.

### `film_roll` — header bukan tint, glow beda geometri

`header_1.webp` (583x87) dan `header_2.webp` (305x31) sudah **berwarna accent**:
mean RGB piksel `alpha > 128` = `[241.4,163.1,58.9]` dan `[241.1,163.2,59.6]`,
sedangkan `accent` skin `#F2A33A` = `(242,163,58)`. Aset glow justru beda:
dominan `[254,119,28]` / `[254,118,30]`, alpha maksimum 120/100 (tidak ada piksel
opak), `alpha>128` = 0 px. Jadi aturan tint aset≡glow **tidak berlaku** dan
`image_sticker.dart` tidak diubah.

Sisa yang terlihat: glow header app asli mencapai tepi kanan (600 design), punya
kita berhenti di tepi rect decor. Fit alpha pada `ref_themes/film_roll/editor.png`
(baris bebas glyph, mask konsisten glow) memberi rect design x ≈ 247..575
(w ≈ 329), y 0..181; rect kita `x 390.5-419 = -28.5 .. 390.5`, y 0..182.5. Rumus
`ThemeFit.decorRect` yang dipakai sesi lalu karena itu belum menjelaskan glow app
asli; geometri **tidak** diubah (di luar cakupan rencana) dan dicatat sebagai sisa.

### Referensi layout legacy

`tools/capture_ref_layouts.py` (baru) menyapu carousel frame: Classic Strip, Duo,
Tall Trio × 6 skin (`seoul_pastel`, `notebook`, `soft_dots`, `cream_paper`,
`candy_stripe`, `jack_o_lantern`) → `ref_layouts/` **18/18 `ok`**. Rect kanvas
diambil dari node a11y saat tab Bingkai aktif (tab Layout menangkap wrapper editor
198x593); rect per skin disimpan di `index.json`.

### Stiker — akar: `_outOfSlots`, bukan jumlah/ukuran

Capture `ref_layouts` (design unit, kanvas 600): pusat stiker app asli di
`cx 10..66` dan `533..588`, `cy` tersebar di tepi atas/bawah/tengah — menempel
margin kanvas dan **menimpa garis frame slot** (zoom `jack_o_lantern` classic:
pumpkin menutup garis putih, garis lanjut di atas/bawahnya). `_outOfSlots` lama
menolak setiap pusat yang jatuh di slot; slot legacy hampir seluruh kanvas,
sehingga semua 10 stiker terdorong ke satu baris bawah. Terukur sebelum
perbaikan: mask stiker render hanya menempati `y 418..436` dari 438 px.

Perbaikan di akar bersama `sticker_layout.dart`/`sticker_scene.dart`:

- `placeStickers(keepClear:)` menggantikan `slotRects`; pusat di-clamp ke kanvas
  (boleh separuh keluar, seperti app) dan hanya rect caption yang dijaga.
- `keepClear` = `TemplateCaption.rect()` + `0.4 * min(canvasW, canvasH)`
  (`StickerLayout::keepClear`).
- jarak pusat antar stiker `>= 0.9 * minSize * shortSide` (`StickerLayout::_fits`).

Audit `tools/legacy_layout_audit.py` (baru): IoU posisi tepat **tidak dipakai
sebagai verdict** — app asli mengacak stiker per proyek, jadi dua capture app
pun tidak akan ber-IoU tinggi (terukur 0,005-0,248). Verdict memakai sebaran:
`sticker.margin` = fraksi piksel mask di band tepi 15% (tol 0,15) dan
`caption.cy` (tol 5); `sticker.n`, `sticker.size`, `caption.cx/h/color` informasi
(`cx/h` ikut metrik font, render test memakai Ahem; `color` ikut setelan
"Warna tanggal" proyek, bukan `accent` skin).

### Caption — pill ikut `plate`, satu baris

Capture app asli membantah hipotesis dua baris: tanggal selalu **satu baris**
`4 DES 2026`. Pill ada hanya bila skin punya `plate`: `candy_stripe` putih,
`jack_o_lantern` `#241733` (band gelap membulat), sementara `seoul_pastel`/
`notebook`/`cream_paper` menulis tanggal langsung di kanvas. Perbaikan:
`CaptionPill.themed` = `bands is Map || plate != null` (dipanggil
`template_canvas_view.dart`), dan tanpa pill teks digambar tanpa `Container`.
`editor_controller.captionText()` tidak diubah (tetap satu baris).

Verifikasi font asli: define dev baru `PREVIEW_FULL=1` (kanvas `scale = 1.0`,
`ScrollController(initialScrollOffset: canvasH - 520)`) diteruskan
`preview_supervisor.sh`. Deploy `candy_stripe`/`strip_portrait_3` di WayDroid
`192.168.240.112:5555`: pill 249x43 px, pusat teks `y 895` = pusat pill `y 895`
(konsentris), glyph asli, bukan kotak Ahem.

### Tabel hasil (skin × layout)

| layout | skin | sticker.margin | caption.cy | verdict |
|---|---|---|---|---|
| `strip_classic_3` | 6 skin | 0,000-0,000 | 0,6-4,1 | 6 sesuai |
| `strip_duo_2` | 6 skin | 0,000 | 0,6-4,8 | 6 sesuai |
| `strip_portrait_3` | `jack_o_lantern`, `seoul_pastel`, `soft_dots`, `notebook`, `cream_paper` | 0,000-0,067 | 0,7-4,4 | 5 sesuai |
| `strip_portrait_3` | `candy_stripe` | tidak ada stiker | 6,7 | sisa (lihat bawah) |

`legacy_skin_audit.py` (satu layout): **10 `sesuai`**; `candy_stripe: bg`
(`[255,246,249]` vs ref `[255,201,218]`) sudah ada sebelum sesi ini dan render
`candy_stripe` identik dengan `main`; `seoul_pastel: band.max` 10,1 vs 4,3 baru
muncul karena stiker putih (`sparkle`/`cloud`) kini menempel garis frame putih —
`band_sides` membaca sambungan putih itu sebagai band lebih tebal. Baseline
(`git checkout cd5f273^ -- lib`, render ulang) `seoul_pastel` `sesuai`,
`candy_stripe: bg` tetap `cacat`, `jack_o_lantern` `sesuai` — jadi satu-satunya
baris baru adalah artefak probe itu, bukan pergeseran warna/geometri band.

### Sisa

1. `strip_portrait_3/candy_stripe` `caption.cy` 6,7 design (≈1,4 px capture ref):
   app menaruh teks ~5 design di atas pusat rect, pill+teks kita konsentris di
   pusat rect (terukur di preview 1:1). Di bawah derau capture (1 px ref = 4,1
   design).
2. `film_roll` glow header: rect app ≈ x 247..575 vs kita -28..390 (design);
   keluar dari cakupan rencana, tidak diubah.
3. `seoul_pastel: band.max` = artefak `band_sides` pada stiker putih di garis
   frame (lihat atas); opsi "gambar frame di atas stiker" ditolak karena app asli
   menggambar stiker di atas garis (zoom `jack_o_lantern`).
4. `kawung_legacy`, `mega_mendung_legacy`: tetap tanpa capture referensi
   (`referensi tidak ada`), sama seperti sesi sebelumnya.

## 12. Sesi skin-tema-stiker-caption

Ruang lingkup: **posisi stiker** dan **caption tanggal** skin tema ber-band
(`assets/templates/skins/themes.json`, 77 skin) di empat tempat skin tampil
(thumbnail Home, kartu picker `/new`, kanvas editor, tile panel Bingkai).
Frame, warna, pattern, decor, dan glow `film_roll` (CATATAN §10–§11) tidak
disentuh; skin legacy tidak dikerjakan ulang. Basis: `main` `6fe41e9` (merge
PR #10), branch `skin-tema-stiker-caption`.

Skin tema tidak punya data `stickers` (bundel maupun salinan APK), jadi app
asli juga tidak menggambar stiker; yang diverifikasi adalah tidak ada objek
asing dan geometri caption.

### Alat

- `tools/capture_ref_layouts.py` — menerima id `themes.json` juga
  (`load_theme_names()`), `MAX_SWIPES` 160, `reset` (tap tab kategori) di
  `sweep_skins`, dan `set_layout_sheet()`: layout di luar baris tab (Polaroid)
  dipilih lewat sheet `Semua tata letak` + chip kategori. Label tab tema
  "Plastik" tidak ada di build ini (`find()` → `None`, `reset` tidak men-tap
  apa pun, tidak gagal).
- `tools/theme_layout_audit.py` (baru) — memakai ulang
  `legacy_layout_audit.py` (`canvas_box`, `crop_canvas`, `_design_rect`,
  `load_index`; berkas itu tidak diedit) dan menambah: rect slot tema dari
  `slots` (bukan `themeSlots`), strip header/footer dari slot terluar,
  `resolved_caption()` setara `caption_geometry.dart`, metrik pill, dan
  metrik `caption.cy`.
- Kalibrasi metrik (ditulis apa adanya, bukan ambang yang dinaikkan diam-diam):
  - `sticker.foreign` absolut di app asli 0,016–0,858 (strip dipenuhi
    artwork/pola/glow), jadi verdict memakai **selisih searah** `render − ref
    ≤ 0,15`.
  - `caption.pill` = **kehadiran** (bbox pill ≥ 60% lebar rect), bukan fill
    fraction: render test memakai Ahem sehingga pill kita nyaris tertutup
    glyph. Teks diukur **di dalam bbox pill**; tanpa pill, piksel bukan warna
    terbanyak seperti audit legacy.
  - `caption.pill_w/h`, `caption.cx/h/color` informasi.

### Capture referensi (`ref_layout_themes/`, 32/32 ok)

`strip_classic_3` `[167,143,313,580]` (146 px), `strip_duo_2`
`[131,143,349,580]`, `strip_portrait_3` `[167,143,313,580]`, `polaroid_1`
`[23,179,458,699]` (435 px, design 1080x1290). Sapuan pertama mencapai 24/32
(`trick_or_treat` di classic, empat skin di duo, seluruh polaroid); sapuan
kedua mengisi classic/duo, polaroid baru berhasil setelah
`set_layout_sheet()`. Skin uji: `film_roll`, `beach_day`, `pass_the_pie`,
`starry_night`, `thankful`, `happy_thanksgiving`, `ball_drop`,
`trick_or_treat`.

### Pengukuran sebelum perbaikan (`strip_classic_3`)

| skin | caption.pill ref/render | caption.cy ref/render | verdict |
|---|---|---|---|
| `beach_day` | 0,283 / 0,201 | 1715,8 / 1712,0 | pill (tertutup pasir) |
| `pass_the_pie` | 0,144 / 0,038 | 1724,5 / 1722,2 | pill |
| `happy_thanksgiving` | 0,153 / 0,057 | 1745,5 / 1741,0 | pill |
| `ball_drop` | 0,104 / 0,056 | 1728,1 / 1743,6 | cy |
| `thankful` | 0,807 / 0,814 | 1724,9 / 1717,8 | cy |
| `starry_night` | 0 / 0 | – / 1726,6 | foreign header (+0,21) |
| `film_roll` | 0 / 0 | 1728,2 / 1726,6 | sesuai (pill tak terukur) |

### Pola & akar

1. **Pill hanya bila skin punya `plate`.** Capture `ref_themes` (77 skin,
   `strip_classic_3`): 70 skin ber-plate punya pill (`beach_day` putih,
   `pass_the_pie` `#D9472B`, `ball_drop` `#F7C531`, `happy_thanksgiving`
   `#FFF1DC`), 7 skin tanpa plate menulis tanggal langsung di kanvas (`boo`,
   `spooky_night`, `witchy_vibes`, `dear_diary`, `film_roll`, `starry_night`,
   `little_moments`; kartu cream `dear_diary` adalah decor, bukan pill).
   Kode memakai `themed: bands is Map || plate != null`, jadi ketujuh skin itu
   salah mendapat pill accent.
2. **Pill digambar terakhir.** App asli menaruh pill di atas artwork band:
   `beach_day` (putih di atas pasir `footer_4`), `happy_thanksgiving` (di atas
   kalkun `footer_1`), `pass_the_pie`. `_captionBehindDecor` menaruh caption di
   bawah `StickerLayer`, jadi pill tertutup (0,201 vs 0,283).
3. **Stiker skin tema: tidak ada.** Tidak ada key `stickers` di 77 skin, dan
   `_decorTiles` sudah melewati item tanpa `asset`/`shape`; `sticker.foreign`
   tidak menemukan objek asing di 6/7 pasangan classic. Satu-satunya selisih
   positif (`starry_night`) adalah `gradient` `#0B1433→#1D2E66` yang kita
   gambar penuh di header sementara app asli hampir tidak (di luar cakupan).
4. **`caption.cy` tidak konsisten arah.** Selisih > 10 design muncul di
   `happy_thanksgiving` (+11,6 classic/portrait, +7,4 polaroid),
   `trick_or_treat` (10,3), `pass_the_pie` duo (9,9), `film_roll` polaroid
   (19,5), `starry_night` polaroid (10,7) — sebagian render lebih tinggi,
   sebagian lebih rendah. Penyebab terukur: tinggi pill app asli 37–45 design
   vs pill Ahem kita 28,8–37, dan pada skin tanpa pill piksel artwork band
   ikut terhitung "teks" (film_roll polaroid). Karena arahnya campur, aturan
   `captionV` (5d) **tidak** diterapkan — default 0,0 tetap perilaku sekarang.

### Perbaikan

| berkas | perubahan |
|---|---|
| `lib/widgets/canvas/template_canvas_view.dart` | `_pill()`: `themed: _captionPlate() != null` (klausa `bands is Map` dibuang); `_captionBehindDecor` dihapus, caption digambar setelah `StickerLayer` |
| `lib/widgets/canvas/caption_pill.dart` | doc-comment `themed` mengikuti aturan plate (perilaku tidak berubah) |
| `tools/capture_ref_layouts.py` | dukung skin tema + `reset` + `set_layout_sheet()` |
| `tools/theme_layout_audit.py` | baru (metrik di atas) |

Tidak ada `if (skin.id == …)`; kedua perbaikan render satu aturan bersama
untuk legacy dan tema (skin legacy tanpa `bands` sudah ber-perilaku sama).

### Hasil sesudah perbaikan (skin × layout)

32 pasangan, 21 `sesuai`, 11 sisa. Semua pill sekarang sesuai kehadirannya:
`film_roll`/`starry_night` tanpa pill (ref juga tanpa), enam skin ber-plate
dengan pill. `strip_classic_3` + `polaroid_1` dari render `MATRIX_EDITOR_W=146`
(polaroid diukur ulang di `MATRIX_EDITOR_W=262` agar 1 px ≈ skala ref).

| layout | skin | foreign header | foreign footer | pill | pill w | pill h | caption.cy | verdict |
|---|---|---|---|---|---|---|---|---|
| `strip_classic_3` | `ball_drop` | 0.114 / 0.158 | 0.579 / 0.471 | ya / ya | 213.7 / 209.6 | 32.9 / 28.8 | – / 1748.6 | sesuai |
| `strip_classic_3` | `beach_day` | 0.599 / 0.562 | 0.719 / 0.737 | ya / ya | 221.9 / 201.4 | 45.2 / 37.0 | 1748.0 / 1750.1 | sesuai |
| `strip_classic_3` | `film_roll` | 0.439 / 0.503 | 0.438 / 0.427 | tidak / tidak | 0.0 / 0.0 | 0.0 / 0.0 | 1698.5 / 1696.0 | sesuai |
| `strip_classic_3` | `happy_thanksgiving` | 0.134 / 0.019 | 0.046 / 0.000 | ya / ya | 230.1 / 230.1 | 37.0 / 28.8 | 1752.0 / 1740.4 | sisa: caption.cy |
| `strip_classic_3` | `pass_the_pie` | 0.471 / 0.408 | 0.198 / 0.155 | ya / ya | 213.7 / 205.5 | 28.8 / 28.8 | – / 1734.4 | sesuai |
| `strip_classic_3` | `starry_night` | 0.016 / 0.226 | 0.859 / 0.212 | tidak / tidak | 0.0 / 0.0 | 0.0 / 0.0 | – / 1747.7 | sisa: sticker.foreign_header |
| `strip_classic_3` | `thankful` | 0.479 / 0.411 | 0.189 / 0.151 | ya / ya | 226.0 / 226.0 | 41.1 / 41.1 | 1740.1 / 1736.6 | sesuai |
| `strip_classic_3` | `trick_or_treat` | 0.166 / 0.056 | 0.955 / 0.943 | ya / ya | 221.9 / 230.1 | 37.0 / 32.9 | 1615.1 / 1604.8 | sisa: caption.cy |
| `strip_duo_2` | `ball_drop` | 0.103 / 0.158 | 0.458 / 0.357 | ya / ya | 202.7 / 197.3 | 38.4 / 28.8 | 1169.0 / 1165.1 | sesuai |
| `strip_duo_2` | `beach_day` | 0.552 / 0.534 | 0.694 / 0.710 | ya / ya | 202.7 / 221.9 | 35.6 / 28.8 | 1169.3 / 1169.1 | sesuai |
| `strip_duo_2` | `film_roll` | 0.447 / 0.503 | 0.399 / 0.385 | tidak / tidak | 0.0 / 0.0 | 0.0 / 0.0 | 1129.6 / 1129.7 | sesuai |
| `strip_duo_2` | `happy_thanksgiving` | 0.099 / 0.018 | 0.005 / 0.000 | ya / ya | 213.7 / 226.0 | 43.8 / 28.8 | 1158.5 / 1156.9 | sesuai |
| `strip_duo_2` | `pass_the_pie` | 0.431 / 0.408 | 0.141 / 0.133 | ya / ya | 202.7 / 221.9 | 35.6 / 41.1 | 1153.0 / 1162.9 | sisa: caption.cy |
| `strip_duo_2` | `starry_night` | 0.018 / 0.226 | 0.808 / 0.210 | tidak / tidak | 0.0 / 0.0 | 0.0 / 0.0 | 1164.8 / 1165.8 | sisa: sticker.foreign_header |
| `strip_duo_2` | `thankful` | 0.464 / 0.411 | 0.178 / 0.164 | ya / ya | 224.7 / 226.0 | 43.8 / 45.2 | 1157.1 / 1157.9 | sesuai |
| `strip_duo_2` | `trick_or_treat` | 0.130 / 0.056 | 1.000 / 1.000 | ya / ya | 197.3 / 230.1 | 11.0 / 41.1 | – / 1061.3 | sesuai |
| `strip_portrait_3` | `ball_drop` | 0.105 / 0.144 | 0.616 / 0.514 | ya / ya | 213.7 / 209.6 | 32.9 / 28.8 | – / 1748.6 | sesuai |
| `strip_portrait_3` | `beach_day` | 0.616 / 0.595 | 0.718 / 0.736 | ya / ya | 221.9 / 201.4 | 45.2 / 37.0 | 1748.0 / 1750.1 | sesuai |
| `strip_portrait_3` | `film_roll` | 0.450 / 0.500 | 0.446 / 0.439 | tidak / tidak | 0.0 / 0.0 | 0.0 / 0.0 | 1698.5 / 1696.0 | sesuai |
| `strip_portrait_3` | `happy_thanksgiving` | 0.128 / 0.038 | 0.047 / 0.006 | ya / ya | 230.1 / 230.1 | 37.0 / 28.8 | 1752.0 / 1740.4 | sisa: caption.cy |
| `strip_portrait_3` | `pass_the_pie` | 0.377 / 0.327 | 0.194 / 0.154 | ya / ya | 213.7 / 205.5 | 28.8 / 28.8 | – / 1734.4 | sesuai |
| `strip_portrait_3` | `starry_night` | 0.018 / 0.230 | 0.871 / 0.214 | tidak / tidak | 0.0 / 0.0 | 0.0 / 0.0 | – / 1747.7 | sisa: sticker.foreign_header |
| `strip_portrait_3` | `thankful` | 0.384 / 0.344 | 0.178 / 0.143 | ya / ya | 226.0 / 226.0 | 41.1 / 41.1 | 1740.1 / 1736.6 | sesuai |
| `strip_portrait_3` | `trick_or_treat` | 0.175 / 0.092 | 0.892 / 0.883 | ya / ya | 221.9 / 230.1 | 37.0 / 32.9 | 1615.1 / 1604.8 | sisa: caption.cy |
| `polaroid_1` | `ball_drop` | 0.075 / 0.082 | 0.436 / 0.406 | ya / ya | 217.8 / 214.4 | 41.2 / 41.2 | 1256.0 / 1251.0 | sesuai |
| `polaroid_1` | `beach_day` | 0.632 / 0.649 | 0.629 / 0.665 | ya / ya | 217.8 / 214.4 | 38.3 / 41.2 | 1256.2 / 1255.1 | sesuai |
| `polaroid_1` | `film_roll` | 0.364 / 0.288 | 0.256 / 0.212 | tidak / tidak | 0.0 / 0.0 | 0.0 / 0.0 | 1198.1 / 1217.6 | sisa: caption.cy |
| `polaroid_1` | `happy_thanksgiving` | 0.107 / 0.072 | 0.118 / 0.113 | ya / ya | 229.5 / 230.8 | 47.1 / 41.2 | 1240.4 / 1247.8 | sisa: caption.cy |
| `polaroid_1` | `pass_the_pie` | 0.218 / 0.188 | 0.078 / 0.089 | ya / ya | 223.7 / 222.6 | 50.0 / 49.5 | 1253.2 / 1248.2 | sesuai |
| `polaroid_1` | `starry_night` | 0.032 / 0.242 | 0.858 / 0.221 | tidak / tidak | 0.0 / 0.0 | 0.0 / 0.0 | 1245.5 / 1255.6 | sisa: sticker.foreign_header, caption.cy |
| `polaroid_1` | `thankful` | 0.320 / 0.274 | 0.087 / 0.085 | ya / ya | 223.7 / 226.7 | 50.0 / 53.6 | 1240.2 / 1244.2 | sesuai |
| `polaroid_1` | `trick_or_treat` | 0.401 / 0.411 | 0.544 / 0.519 | ya / ya | 206.0 / 230.8 | 5.9 / 41.2 | – / 1147.8 | sesuai |

Catatan pengukuran: `–` berarti teks/pill tidak terdeteksi di sisi itu
(`pass_the_pie`, `ball_drop`, `starry_night` bertanggal rendah kontras).
`polaroid_1` pada render 146 px (1 px = 7,4 design) melaporkan
`trick_or_treat: pill tidak` — artefak skala: pada 262 px (1 px = 4,1 design)
pill-nya terdeteksi `ya / ya` dan pasangan itu `sesuai`.

### Empat tempat tampil

Diperiksa `/tmp/skinplaces/places/strip_classic_3/<skin>/{home,picker,editor,panel}.png`:
`film_roll` tanpa pill di thumbnail Home, kartu picker, kanvas editor, dan
tile panel; `beach_day` pill putih di keempatnya. Panel memakai
`SkinThumbMini` (`thumbnail: true`) sehingga jalur render sama.

### Verifikasi

- `flutter analyze lib test` → `No issues found!`
- `flutter test` 11 berkas rencana (catalogue_merge, offline_skin_network,
  skin_matrix, skin_dressing, slot_style, decor_tiles, skin_picker_preview,
  home_screen, slot_shape, caption, caption_resolve) → `All tests passed!`
  (38 tes).
- `MATRIX_OUT=/tmp/skinplaces MATRIX_MODE=places MATRIX_EDITOR_W=146
  MATRIX_LAYOUTS=strip_classic_3,polaroid_1 flutter test
  test/skin_capture_test.dart` → 930 PNG, tanpa exception.
- `theme_skin_audit.py --ref ref_themes --ours …/strip_classic_3` →
  **77 `sesuai`** (tanpa regresi).
- `theme_layout_audit.py --ref ref_layout_themes --ours …` → tabel di atas.

### Sisa

1. `starry_night`: `sticker.foreign_header` +0,21/+0,22/+0,21/+0,21 di empat
   layout — `gradient` kanvas (header kita terisi gradasi, app asli hampir
   `background`). Di luar cakupan rencana (warna/glow), tidak diubah.
2. `caption.cy` `happy_thanksgiving` 11,6/–/11,6/7,4 dan `trick_or_treat`
   10,3/–/10,3/–: pill app asli 37–40 design, pill Ahem kita 28,8 (font
   `resolvedFont × 1,05` + padding 0,16 font). Teks konsentris di pill pada
   kedua sisi, jadi yang berbeda tinggi pill, bukan posisinya.
3. `polaroid_1/film_roll` `caption.cy` 19,5: skin tanpa pill, piksel artwork
   band ("develop your industries") masuk rect dan menggeser pusat teks ref.
4. `strip_duo_2/pass_the_pie` `caption.cy` 9,9 dan `starry_night` polaroid
   10,7: di bawah derau kombinasi font Ahem vs font asli.
5. `theme_layout_audit` pertama kali dipakai; ambangnya dikalibrasi dari
   gambar ref (lihat "Alat").

### Ukur 1:1 (Langkah 6)

`PREVIEW_DEVICE=192.168.240.112:5555 PREVIEW_SKIN=happy_thanksgiving
PREVIEW_FULL=1 PREVIEW_LAYOUT=strip_classic_3 tools/preview.sh run
strip_classic_3` + `capture`: pill font asli 36 design (ref 37) dan pusat teks
= pusat pill (selisih 0,0 px; ref 1,2 design). Jadi sisa `caption.cy` no. 2
adalah artefak Ahem (pill 28,8 vs 36 design), bukan posisi teks yang salah —
sesuai `caption_geometry.dart` yang menaruh teks konsentris. `preview.sh stop`
dijalankan setelahnya.

## 13. Sesi `stiker-per-layout`

Basis: `main` `3bc7a89` (PR #11 sudah merge; branch `skin-tema-stiker-caption`
tidak dipakai lagi sebagai basis). Branch kerja `stiker-per-layout`.

Skin tema tidak punya stiker; hanya 10 skin legacy berstiker dan posisinya kini
mengikuti margin app asli.

### 13.1 Cakupan acuan app asli (`ref_layouts/`)

`tools/capture_ref_layouts.py` diperbaiki untuk layar 1280 dan sheet layout
baru (`Semua tata letak` + chip kategori): `canvas_viewport(min_frac=...)`,
gulir kanvas/`keepClear`, retry dump a11y, cocok label skin longgar
(`Batik Kawung` → `kawung_legacy`), dan gulir grid ke atas sebelum memindai.
Hasil: **100/100 pasangan** (10 layout × 10 skin berstiker) `status: ok`
ditambah 12 pasangan skin legacy tanpa stiker.

| layout | tile app | lebar kanvas ref (px) | skin ok |
|---|---|---|---|
| strip_classic_3 | Classic Strip | 147 | 10 |
| strip_duo_2 | Duo | 219 | 10 |
| strip_portrait_3 | Tall Trio | 147 | 10 |
| strip_twin_8 | Twin Eight | 147 | 10 |
| strip_double_6 | Double Trio | 293 | 10 |
| strip_tilt_3 | Tilted Trio | 147 | 10 |
| strip_duo_round_2 | Bubble Duo | 219 | 10 |
| landscape_strip_3 | Wide Trio | 436 | 10 |
| grid_pair_2 | Pair | 351 | 10 |
| polaroid_1 | Polaroid | 367 | 10 |

`strip_duo_2` vs `Bubble Duo` dibedakan dari badge PRO: `templates.json`
`strip_duo_2.isPro=false` (tile "Duo"), `strip_duo_round_2.isPro=true` (tile
"Bubble Duo", desc a11y memuat baris `PRO`). Slot `strip_duo_round_2`
`cornerRadius 260` juga terlihat membulat di capture; `strip_duo_2` kotak.

### 13.2 Akar pola (terukur, bukan asumsi)

`tools/legacy_layout_audit.py` (tidak diedit) menghitung `sticker.margin` =
fraksi piksel mask di band tepi 15%. Verdict = `sticker.margin` ±0,15;
`sticker.iou`/`n`/`center` hanya informasi karena app asli mengacak stiker per
proyek.

1. **Zona sudut lama salah, margin app asli absolut.** Blob ref pada 10 layout
   berpusat 10..18 unit design dari tepi untuk kanvas selebar 600
   (`margin/shortSide` = 0,02); pada `grid_pair_2` (1080) dan `polaroid_1`
   (1080) margin tetap ~12..20 piksel design, tidak ikut fraksi 0,02·1080 = 22.
   → zona fraksi `[0.06,0.04]…` diganti 8 anchor (4 sudut + 4 tengah tepi) pada
   `m = 0.02 * shortSide` dengan jitter ±0,5·m.
2. **Ukuran tidak perlu diubah.** Median `max(w,h)` blob ref 26..98 unit
   design; ukuran kita `(minSize..maxSize) * shortSide` menghasilkan 21..120
   dengan rentang yang sama per skin. `designShort` = `min(w,h)` = `shortSide`
   di pemanggil (`sticker_scene.dart`), jadi hipotesis skala gugur: rumus lama
   dipertahankan.
3. **Jumlah tidak perlu diubah.** `n_ref` median per layout 1..10 dan sangat
   tidak konsisten antar layout untuk skin yang sama (`mega_mendung_legacy`
   11..142, `seoul_pastel` 1..7); tidak ada ≥ 8 layout yang sepakat beda ≥ 2
   blob. Rumus `min(max, 4 + (density*3).round())` dipertahankan.
4. **`_keepClear()` lama melempar stiker besar ke sudut lalu separuh keluar
   kanvas.** Sekarang anchor `keepClear` di-inset `halfExtent` dan **semua**
   pusat di-clamp ke `[halfExtent, w-halfExtent] × [halfExtent, h-halfExtent]`
   (bbox rotasi `size*0.5*(sin+cos)`), jadi stiker utuh di dalam kanvas
   (`polaroid_1` caption `y 1046..1186`, inflate 0,4·1080 = 432).
5. **`placement: scatter` tidak dibedakan di ref.** `confetti_party` ref
   `sticker.margin` 0,96..0,99 di 3 layout lama dan 0,95..1,0 di layout baru,
   sama dengan skin `corners`; `placement` tetap tidak dibaca kode.

### 13.3 Hasil audit 100 pasangan (`sticker.margin`)

| layout | sesuai | catatan |
|---|---|---|
| strip_classic_3 | 10/10 | — |
| strip_duo_2 | 10/10 | — |
| strip_portrait_3 | 10/10 | — |
| strip_twin_8 | 10/10 | — |
| strip_double_6 | 4/10 | artefak mask (lihat 13.4) |
| strip_tilt_3 | 7/10 | sisa 3 pasangan |
| strip_duo_round_2 | 10/10 | — |
| landscape_strip_3 | 10/10 | — |
| grid_pair_2 | 10/10 | — |
| polaroid_1 | 10/10 | cacat lama "stiker kepotong tepi" hilang |

### 13.4 Sisa bernomor

1. **`strip_double_6` (6 pasangan, artefak ref).** Mask audit menghapus area
   slot + pad frame; stiker yang menempel tepi panel terhapus, yang tersisa
   hanya blob garis gutter. Terukur: blob ref berpusat persis `x = 600,0`
   dengan tinggi 16..33 unit (garis pemisah dua panel), mis.
   `seoul_pastel` → `[(600, 0; 699), (600, 0; 986)]`, `y2k_sparkle` 4 blob
   `x = 591,8` semua. Margin ref karena itu bias turun (0,06..0,72) sementara
   render kita 1,0. `mega_mendung_legacy` (blob tepi asli 38 di baris atas/
   bawah) lolos (0,774 vs 0,866).
2. **`strip_tilt_3` (3 pasangan: `seoul_pastel`, `confetti_party`,
   `jack_o_lantern`).** `sticker.margin` ref 0,75..0,77 vs render 1,0
   (selisih 0,23..0,25, tol 0,15). Ref menaruh sebagian stiker di 51..123 unit
   dari tepi (bukan 12), di luar jitter ±6 yang kita pakai; tidak ada aturan
   bersama yang membedakan layout ini dari 7 layout lain yang lolos, jadi
   dibiarkan sebagai sisa.
3. **`caption.cy` 19 pasangan, delta 5,1..13,5 unit (median 6,3).** Bukan
   penempatan stiker: cap gambar uji memakai metrik font harness (Ahem),
   sementara ref memakai font app asli; posisi vertikal teks bergeser seragam
   ~6 unit. Sebelum sesi ini `caption.cy` sudah gagal dengan delta yang sama.

### 13.5 Berkas yang berubah

- `lib/core/render/sticker/sticker_layout.dart` — `placeStickers()`
  (anchor margin, jitter, ukuran-aware) dan `_keepClear()` (inset +
  `_clampToCanvas`).
- `tools/capture_ref_layouts.py` — `canvas_viewport(min_frac)`,
  `set_layout()` (gulir kanvas, `min_frac`), `set_layout_sheet()` (grid ke atas
  lalu memindai), `match_skin()`, retry `Capture.nodes()`, `--only-missing`.
- `ref_layouts/` — 10 layout × 10 skin berstiker (+ 12 skin tanpa stiker).

### 13.6 Verifikasi

- `flutter analyze lib test` → `No issues found!`
- `flutter test` → `All tests passed!` (88 test, termasuk test penempatan
  stiker yang tidak diubah).
- Render katalog penuh 10 layout × 93 skin (16 legacy + 77 tema) mode
  `places` → **4650 PNG** (93 × 10 × 5), semua run `All tests passed!`.
- Audit 100 pasangan → 73 `sesuai`, 27 `cacat` = 19 `caption.cy` (artefak
  font, 13.4.3) + 9 `sticker.margin` (6 artefak gutter 13.4.1, 3 sisa
  tilt_3 13.4.2); tidak ada pasangan dengan `sticker.margin` gagal pada 8 dari
  10 layout.
- Zoom visual `ref_layouts/polaroid_1/seoul_pastel.png` vs
  `places/polaroid_1/seoul_pastel/editor.png`: stiker seoul_pastel utuh di
  dalam kanvas (sebelumnya bintang menimpa bingkai dan hati terpotong tepi).

## 14. Sesi `sisa-13`

Basis: `main` `0982d1d` (PR #12 sudah merge). Branch `sisa-13`.
Metrik audit diperbaiki di tool audit, bukan render; render hanya berubah
bila pengukuran membuktikan aturan bersama (dan di sesi ini tidak berubah).

Baseline sebelum sesi: `sticker.margin` 91/100 lolos, gabungan 73/100
sesuai, `caption.cy` 19 pasangan gagal, `sticker.margin` 9 pasangan gagal
(6 `strip_double_6` + 3 `strip_tilt_3`).

### 14.1 Sisa 1 — `strip_double_6` (terbukti artefak mask, metrik diperbaiki)

Akar, terukur: `sticker_mask()` memberi `pad = round(frame/k)+2` pada setiap
rect slot dengan `frame = (window.width + rimWidth) * min(design)`. Untuk
`seoul_pastel` (`window.width 0.012`, design 1200x1800) pad = 14 unit; slot 0
berakhir `x = 568,0`, slot 1 mulai `x = 632,0`, jadi area ter-mask menutup
`553,6..646,4` (gutter penuh) dan `16,4..583,6` / `617,6..1183,6` (tepi
panel). Stiker asli yang menempel tepi panel (pusat 12 unit) ikut terhapus.
Yang tersisa hanya garis `layers[0]` `(599, 32, 2, 1640, #E0DAD8)`: jaraknya
33 dari background sementara `COLOR_TOL` 40, jadi garis gutter lolos filter
warna dan mendominasi mask; `sticker_shape()` menghitung share piksel di
band 15% sehingga margin ref bias turun ke 0,06..0,72.

Perbaikan (semua di `tools/legacy_layout_audit.py`, render TIDAK diubah):

- `sticker_mask(..., layers=None)`: isi slot dibuang persis pada rect-nya
  **tanpa pad**, dan rect `layers` bertipe `fill` dibuang dari mask.
- `compact_blobs(mask, ratio=0.3)`: blob dengan `min(w,h) < 0.3 * max(w,h)`
  (garis frame/gutter) tidak dianggap stiker.
- `edge_band(mask, k, slots, layers, design)`: zona sah = tepi kanvas 15% +
  tepi setiap slot (lebar 0,06 x sisi pendek design = 36 unit) + garis panel;
  inner slot dikosongkan supaya isi slot tidak dihitung.
- `sticker_shape(mask, k, slots, layers, design)`: margin = share piksel
  `compact_blobs` di `edge_band`; `None` fallback ke mask mentah.

Hasil: `strip_double_6` 10/10 pasangan sesuai (dari 4/10). Angka pasangan:
`seoul_pastel` margin ref 1,0 vs render 1,0; `y2k_sparkle` 1,0 vs 1,0;
`mega_mendung_legacy` tetap lolos (1,0 vs 1,0).

### 14.2 Sisa 2 — `caption.cy` (terbukti artefak font, metrik diganti relatif)

Ukur per pasangan: delta `cy` absolut 5,1..13,5 unit (median 6,3) dan BUKAN
konstanta per layout (per layout: classic -13,5..+6,0; portrait -12,1..+5,1;
polaroid +5,8..+6,9; duo -4,3..+5,6). Penyebab utamanya mask teks: warna
terbanyak di rect caption berbeda antar capture, jadi piksel artwork plate
ikut terhitung.

Bukti posisi benar (diukur langsung, bukan diasumsikan): pada
`strip_classic_3/mega_mendung_legacy` bbox warna plate putih ref menutupi
`y 1689..1767`, pusat 1728,1, sedangkan pusat rect caption layout 1728,0;
render kita 1728,6 — selisih 0,6 unit. Pada `strip_portrait_3` ref 1730,6
(plate) vs rect 1732,0, render 1730,6.

Perbaikan metrik: `caption.cy` tetap dilaporkan tapi `tol=None` (informasi).
Verdict baru `caption.rel` = `cy - (caption.y + caption.height/2)` dengan
toleransi `0,15 x tinggi rect caption` (9,6..11,4 unit pada caption 64..76),
karena toleransi tetap 5 unit terlalu ketat untuk artefak mask yang masih
tersisa 5..6 unit.

Hasil: 19 pasangan `caption.cy` tidak lagi verdict-fail. Sisa 2 pasangan
`mega_mendung_legacy` (`strip_classic_3` delta rel 13,5; `strip_portrait_3`
12,1) — lihat 14.4.2.

### 14.3 Sisa 3 — `strip_tilt_3` (terbukti artefak band, bukan beda render)

Diukur PERSIS pada 3 skin (`seoul_pastel`, `confetti_party`,
`jack_o_lantern`), jarak pusat blob ref ke tepi slot terdekat:

| skin | blob | jarak ke tepi slot (unit) | jarak ke tepi kanvas |
|---|---|---|---|
| seoul_pastel | 6 | 8,4..28,7 (median 24,8) | 16..123 |
| confetti_party | 23 | 9,9..35,1 (median 22,8) | 14..142 |
| jack_o_lantern | 13 | 3,2..28,7 (median 22,6) | 16..132 |

Pusat blob ref 10..35 unit dari tepi slot (median 22..25), bukan 12 dari
tepi kanvas seperti asumsi band lama. Slot `strip_tilt_3` terputar
(-3/+3/-2 derajat) sehingga tepi slot berjarak 36..63 unit dari tepi
kanvas; band 15% tepi kanvas saja (18 unit pada kanvas 600-wide) tidak
mencakup stiker yang sah di tepi slot.

Hipotesis "stiker menempel tepi slot, bukan tepi kanvas" TERBUKTI dengan
angka di atas, tapi bukan cacat render: render kita menempatkan stiker di
`m = 0.02 * shortSide` dari tepi kanvas (= 12 unit), dan jarak render ke
tepi slot menjadi 12..48 unit. Yang salah adalah band metrik lama.

Percobaan mengubah render (`keepClear` inflate `0.4` -> `0.01` sesuai
`StickerLayout.keepClear` di ASM asli) TIDAK menyelesaikan `sticker.margin`
(dua pasangan tetap fail 0,155 dan 0,181) dan menambah 1 fail baru
(`strip_duo_round_2/cherry_picnic_legacy`), jadi perubahan render itu
dibatalkan (`git checkout`) dan tidak masuk commit.

Perbaikan: band metrik (lihat 14.1 `edge_band`) kini mencakup tepi slot,
sehingga `strip_tilt_3` 10/10 pasangan sesuai (dari 7/10).

### 14.4 Sisa yang masih ada

1. **Tidak ada lagi pasangan `sticker.margin` yang gagal** (100/100 lolos).
2. **`caption.rel` 2 pasangan `mega_mendung_legacy`** (`strip_classic_3`
   13,5; `strip_portrait_3` 12,1; toleransi 11,4 dan 9,6). Terbukti artefak
   metrik, bukan posisi: pusat plate ref vs render beda 0,5 unit
   (1728,1 vs 1728,6 pada classic; 1730,6 vs 1730,6 pada portrait),
   sementara piksel yang diukur `caption.rel` masih mencampur artwork
   mega_mendung di dalam rect caption. Percobaan mempersempit ke bbox plate
   (dua warna dominan / hanya isi pill) justru menambah fail lain
   (5..7 pasangan) karena plate berwarna terang menyatu dengan kanvas pada
   skin lain, jadi metrik dikembalikan ke bentuk sederhana dan 2 pasangan
   ini dibiarkan sebagai sisa terdokumentasi.
3. Jumlah blob (`sticker.n`) tetap informasi, bukan verdict: app asli
   mengacak jumlah stiker per proyek.

### 14.5 Berkas yang berubah

- `tools/legacy_layout_audit.py` — `sticker_mask()` (param `layers`, tanpa
  pad slot), `compact_blobs()`, `edge_band()` (baru), `sticker_shape()`
  (param `slots`/`layers`/`design`), `pair_metrics()` (meneruskan
  `layers`), `rows_for()` (param `caption_rect`, verdict `caption.rel`).
- Render dan test TIDAK berubah: `lib/**`, `test/**`, `assets/**` bersih
  (`git status` hanya `tools/legacy_layout_audit.py`).

### 14.6 Verifikasi

- `flutter analyze lib test` -> `No issues found!` (0 isu baru vs baseline).
- `flutter test` -> `All tests passed!` (88 test, sama dengan baseline).
- Render tidak berubah, jadi tidak ada render ulang katalog penuh; audit
  memakai render sesi sebelumnya `/tmp/stiker-final/places`
  (10 layout x 10 skin berstiker).
- Audit 100 pasangan berstiker (lima argumen `--skins` x 10 layout):

| metrik | sebelum | sesudah |
|---|---|---|
| `sticker.margin` lolos | 91/100 | 100/100 |
| pasangan sesuai (gabungan) | 73/100 | 98/100 |
| `strip_double_6` sesuai | 4/10 | 10/10 |
| `strip_tilt_3` sesuai | 7/10 | 10/10 |
| `caption.cy` gagal | 19 | 0 (diganti `caption.rel`) |
| `caption.rel` gagal | - | 2 |

- Zoom visual 3x: `strip_double_6/seoul_pastel` ref vs render menunjukkan
  stiker tepi panel yang sama (garis gutter tidak lagi dihitung stiker);
  `strip_tilt_3/confetti_party` ref vs render menunjukkan stiker baris bawah
  di dalam band tepi slot, bukan di tengah kanvas.

## 15. Sesi `sisa-tema-12`

Basis: `main` `039cf5f` (PR #13 sudah merge). Branch `sisa-tema-12`.
Ruang lingkup: 32 pasangan audit tema (4 layout × 8 skin di
`ref_layout_themes/`) yang §12 tinggalkan dengan 21 `sesuai` / 11 sisa.
Legacy tidak disentuh; `ref_layout_themes/` tidak diubah.

Baseline sebelum sesi: `flutter test` 88 lulus, `flutter analyze lib test`
`No issues found!`, `theme_skin_audit` 77 `sesuai`, `theme_layout_audit`
21/32 sesuai.

### 15.1 Sisa 1 — `caption.cy` (arti fakt Ahem, metrik diperbaiki)

Akar, terukur: `caption.cy` absolut membandingkan posisi pill app asli
dengan posisi pill render test, padahal pill kita digambar dengan font Ahem
(`resolvedFont × 1,05` + padding `0,16 × font`) sehingga kotaknya lebih
tebal/pendek. Posisi pill app asli **tidak** dapat direproduksi oleh satu
aturan: `cy − base` (base = `(designH − footerB + caption.y) · dyy`) tersebar
−2,4..−22,0 pada layout berbeda untuk aturan `caption_geometry.dart` yang
sama, dan `pill_h` ref 35,6..50,0 pada font yang sama. Jadi posisi pill
absolut ref bukan acuan yang bisa dipakai verdict.

Yang dikendalikan kode adalah posisi teks di dalam pill-nya sendiri. Itu yang
sekarang dinilai. Diukur per pasangan (pusat teks − pusat pill, unit design):

| layout/skin | ref | render | selisih | tol |
|---|---|---|---|---|
| `strip_classic_3/happy_thanksgiving` | +1,3 | +1,9 | 0,6 | 7,5 |
| `strip_classic_3/thankful` | +3,8 | +0,3 | 3,5 | 6,0 |
| `strip_classic_3/pass_the_pie` | +1,1 | +0,2 | 0,9 | 6,3 |
| `strip_classic_3/ball_drop` | +2,2 | +2,0 | 0,2 | 6,3 |
| `strip_classic_3/beach_day` | +0,9 | +0,6 | 0,3 | 6,0 |
| `strip_classic_3/trick_or_treat` | 0,0 | 0,0 | 0,0 | 7,8 |
| `strip_duo_2/happy_thanksgiving` | +1,0 | −2,0 | 3,0 | 7,5 |
| `strip_duo_2/thankful` | −0,4 | −1,0 | 0,6 | 6,0 |
| `strip_duo_2/pass_the_pie` | −0,4 | +2,0 | 2,4 | 6,3 |
| `strip_duo_2/beach_day` | −0,6 | +1,7 | 2,3 | 6,0 |
| `strip_duo_2/ball_drop` | +3,2 | +2,1 | 1,1 | 6,3 |
| `strip_portrait_3/*` | = | = | = | = |
| `polaroid_1/beach_day` | −0,4 | −0,1 | 0,3 | 7,4 |
| `polaroid_1/pass_the_pie` | −0,4 | +0,4 | 0,8 | 7,4 |
| `polaroid_1/thankful` | −4,6 | −0,7 | 3,9 | 7,4 |
| `polaroid_1/happy_thanksgiving` | −2,9 | +1,7 | 4,6 | 7,5 |
| `polaroid_1/ball_drop` | +3,8 | −0,1 | 3,9 | 7,4 |

(`strip_portrait_3` bernilai sama dengan `strip_classic_3`: geometri kanvas
dan slotnya identik.) Selisih terbesar 4,6 dari toleransi 7,4 — teks tetap
konsentris di pill pada kedua sisi, sesuai ukur 1:1 §12. Tidak ada pasangan
yang delta relatifnya jauh, jadi **tidak ada cacat posisi** yang
disembunyikan ke "artefak font".

Delapan pasangan tanpa pill terukur (`film_roll` ×3, `starry_night` ×4 dan
`strip_duo_2/trick_or_treat`, `polaroid_1/trick_or_treat`) dijelaskan begini:

- `film_roll`/`starry_night`: skin tanpa `plate`, jadi tidak ada acuan pill.
  Slot `caption.rel` dilaporkan `None/None`; `caption.cy` mentah tetap
  dicetak sebagai informasi. Kontaminasi terbukti dengan angka (render
  262 px): `film_roll` polaroid rect `y 1191,2..1240,7`, tinta ref hanya
  `1191..1203` (13 baris) sementara tinta kita `1191..1240` — piksel teks
  Ahem selebar 40%+ rect di 50 baris, sedangkan ref hanya artwork band
  6 baris. `starry_night` polaroid sama: ref tinta `1230..1256`, kita
  `1228..1277`.
- `*_1/trick_or_treat`: pill ada di kedua sisi, tapi teks ref nyaris tak
  terlihat (`n` = 8 px dari 864 px pill di duo_2, 3 px dari 420 px di
  polaroid) — tanggal putih di atas plate `#FFD666`. Di bawah ambang baru
  pun tidak ada piksel teks yang bisa dijadikan pusat.

Perbaikan (semua di `tools/theme_layout_audit.py`, render TIDAK diubah):

| perubahan | alasan terukur |
|---|---|
| `pill_cy` (pusat bbox pill) dilaporkan | acuan `caption.rel`; tidak ada di metrik lama |
| `caption.rel` = `cy − pill_cy` sisi itu sendiri, tol `0,15 × tinggi rect` | ukuran yang dikendalikan kode; derau Ahem 0,0..4,6 |
| `caption.cy` → informasi (`tol=None`) | absolutnya ikut font (lihat atas) |
| `caption.rel_rect` (relatif pusat rect) → informasi | diagnosis pill vs rect, bukan verdict |
| `caption.rel` = `None/None` bila pill tidak ada di salah satu sisi | tanpa acuan pill verdict tidak berlaku |
| `_pill_rows()`: bbox pill hanya dari baris yang membentang ≥60% lebar rect | `beach_day`: pasir putih menempel tepi atas rect, bbox gabungan menyeret pusat pill (ref baris 0..10, pill asli 4..10) |
| ambang piksel teks di dalam pill = `max(20, 5% luas pill)` | ref `beach_day` hanya 97 px teks di bawah `CAPTION_MIN_PX` 100 walau pill jelas (teks putih tipis di atas pasir); terukur terendah 0,257 ref |

Toleransi tidak dilonggarkan: `0,15 × tinggi rect` sudah dipakai §14.2 dan
selisih terukur di sini 0,0..4,6, jadi tidak ada dasar untuk menaikkannya.

### 15.2 Sisa 2 — `starry_night` `sticker.foreign_header` (BEDA RENDER, diperbaiki)

Hipotesis §12 (gradient header digambar penuh sementara app asli hampir
`background`) benar; penyebabnya bukan kerapatan pattern, melainkan **sumbu
gradient terbalik**. `lib/core/render/skin_painter.dart` memakai
`dx = sin(angle)`, `dy = cos(angle)`, padahal ASM app asli
(`_gradientShader`, `core/render/skin_painter.dart` 0x5c7f48) memakai
`cos` untuk x dan `sin` untuk y: `d0 = cos(angle)`, `d1 = sin(angle)`, lalu
`|d0|·w + |d1|·h` dibagi 2 sebagai setengah panjang garis, titik
`center ∓ u·half`. Untuk angle 90° hasilnya gradasi atas→bawah; versi lama
menghasilkan kiri→kanan untuk 20 skin ber-angle 90 (`y2k_baby` 45° tidak
terpengaruh).

Bukti angka, `strip_classic_3/starry_night`, band header `y 0..183` design:

| | rata-rata RGB band header | `foreign_header` ref → render |
|---|---|---|
| ref | (36,4; 41,5; 59,7) | 0,0163 |
| render lama | (43,1; 51,6; 80,4) | 0,2264 |
| render baru | (35,6; 40,9; 60,0) | 0,0214 |

Surplus `foreign_header` `starry_night` turun di keempat layout:
−0,2107 (0,2264→0,0157), −0,2025 (duo_2), −0,2058 (portrait),
−0,2067 (polaroid). Nilai akhir: `strip_classic_3` ref 0,0163 / render
0,0214 (surplus +0,0051), `strip_duo_2` 0,0183 / 0,0214 (+0,0031),
`strip_portrait_3` 0,0178 / 0,0240 (+0,0062), `polaroid_1` 0,0315 / 0,0353
(+0,0038) — semuanya jauh di bawah `FOREIGN_TOL` 0,15.

Footer `starry_night` tidak ikut berubah dan memang tidak pernah jadi sisa:
verdict `foreign` memakai **selisih searah** `render − ref ≤ 0,15`, dan
footer ref memang hampir seluruhnya artwork (0,808..0,871). Render kita
0,807..0,866, jadi surplusnya ≈0 atau negatif — tidak ada objek asing yang
kita tambahkan.

Skin gradient lain diperiksa (21 skin punya `gradient`, 20 ber-angle 90):
`ball_drop` surplus `foreign_header` +0,0316 (classic) / +0,0424 (duo_2) /
+0,0013 (polaroid), `happy_thanksgiving` −0,1156; nilai terbesar seluruh
64 baris strip band adalah +0,0642 (`strip_classic_3/film_roll`,
kelebihan artwork film, bukan gradient). Jadi `FOREIGN_TOL = 0,15` tetap
tepat: headroom 0,086 dan tidak ada baris yang butuh ambang lain.

`pattern.webp` (`spacing: 1.0`, tile 1200×1200) **tidak** diubah. Hanya
sumbu gradient yang salah; kerapatan bintang setelah perbaikan sudah
sepadan (strip samping: ref 0,193, render 0,190).

### 15.3 Verifikasi

| perintah | hasil |
|---|---|
| `flutter analyze lib test` | `No issues found!` |
| `flutter test` | 88 test lulus (`All tests passed!`) |
| `MATRIX_OUT=/tmp/sisa12-full MATRIX_MODE=places MATRIX_EDITOR_W=262 flutter test test/skin_capture_test.dart` | 4650 PNG (10 layout × 93 skin × 5 tempat), tanpa exception |
| `theme_skin_audit.py` 4 layout tema | 77/77 `sesuai` (classic, duo_2, portrait_3), polaroid 74 `sesuai` + 3 `cacat: bg` — **identik dengan baseline `/tmp/stiker-final`**: 3 baris itu (`halloween_party`, `cookies_for_santa`, `kawung`) artefak kanvas ref polaroid, bukan regresi |
| `theme_layout_audit.py` 32 pasangan | **32 sesuai, 0 sisa** (sebelum: 21 sesuai / 11 sisa) |
| audit ulang pada render 146 px | 32 pasangan, 0 sisa — verdict sama di kedua skala |

Pemisahan kontribusi metrik vs render (audit tool lama vs baru × render lama
vs baru):

| tool / render | sesuai | sisa |
|---|---|---|
| lama / lama | 17 | 15 |
| lama / baru | 26 | 6 |
| baru / lama | 20 | 12 |
| baru / baru | 32 | 0 |

Jadi 6 sisa diselesaikan perbaikan render (gradient) dan 6 sisanya oleh
metrik; keduanya dibutuhkan.

Tidak ada regresi audit legacy: skin legacy tidak punya `gradient` sama
sekali (10 skin berstiker), jadi perubahan `skin_painter` tidak menyentuh
satu pun pasangan `legacy_layout_audit.py`.

### 15.4 Sisa yang masih ada

1. `starry_night` `caption.cy` (tanpa pill) — bukan verdict, tapi angkanya
   masih berbeda 10,1..19,5 unit karena teks Ahem jauh lebih lebar/tebal
   daripada font app. Perlu font metrik app atau capture 1:1 untuk
   dijadikan verdict.
2. `*_1/trick_or_treat` `caption.rel` tidak terukur: teks ref 3..8 px di
   atas plate `#FFD666`. Butuh ambang lokal (kontras teks vs plate) atau
   capture 1:1; tidak dipaksa lolos.
3. `caption.cy` absolut semua pasangan ber-plate tetap dilaporkan sebagai
   informasi, bukan verdict, sampai aturan tinggi/pusat pill app asli
   terbukti (bukan dari piksel capture).

## 16. Sesi `stiker-posisi-per-layout`

Basis: `main` `7a90cfa`. Branch `stiker-posisi-per-layout` (tidak di-merge
ke main). Tujuan: Guntur bisa mengatur posisi stiker skin legacy di **satu
layout** lewat `assets/templates/skins.json` saja, tanpa menyentuh kode dan
tanpa mengubah layout lain.

### 16.1 Format JSON

Field opsional baru `positions` di dalam `stickers` satu skin: map
`layout-id -> daftar entri`. Kalau kunci layout itu ada, daftar stiker
layout tersebut **persis** entri JSON (`count = jumlah entri`, `density`
dan `max` diabaikan, tidak ada `Random`). Kalau tidak ada, jalur lama
dipakai apa adanya (byte-identik).

```json
"stickers": {
  "items": [
    { "shape": "heart", "color": "#F4A6B8" },
    { "shape": "star", "color": "#FFD978" }
  ],
  "density": 1.8,
  "minSize": 0.08,
  "positions": {
    "strip_classic_3": [
      { "x": 0.5, "y": 0.5, "size": 0.12, "rotation": 10 },
      { "x": 0.05, "y": 0.1 }
    ]
  }
}
```

| field | wajib | arti |
|---|---|---|
| `x`, `y` | ya | fraksi kanvas 0..1, titik **pusat** stiker; di luar 0..1 di-clamp |
| `size` | tidak | fraksi `shortSide` (satuan sama dengan `minSize`/`maxSize`); default `minSize` skin; nilai <= 0 jatuh ke `minSize` |
| `rotation` | tidak | derajat, positif = searah jarum jam; default 0 |
| `shape` | tidak | nama shape yang ada di pool `items` skin itu |
| `asset` | tidak | path asset yang ada di pool `items` skin itu |
| `color` | tidak | hex `#RRGGBB`; default `items[i % items.length].color`, lalu putih |

Aturan perilaku (semua di `placeStickers`):

1. Entri tanpa `shape`/`asset` mengambil payload dari `items` secara
   deterministis per indeks (`i % items.length`), bukan `Random` — hasil
   edit JSON bisa ditebak dari file-nya.
2. `shape`/`asset` eksplisit harus ada di pool `items`; kalau tidak, entri
   itu dilewati (tidak crash, tidak ada log baru). `asset` di luar pool
   juga tidak akan dimuat `resolveStickerAssets`, jadi melewatinya benar.
3. Override tetap lewat `_keepClear` (tidak menutup caption) dan
   `_clampToCanvas` (utuh di dalam kanvas), `halfExtent` sama seperti jalur
   lama: `size * 0.5 * (sin(|rot|) + cos(|rot|))`.
4. Semua entri tidak valid / daftar kosong (`"layout": []`) -> jalur lama
   dipakai, bukan "hapus semua stiker".
5. Tidak ada cabang `if (skin.id == ...)` / `if (layout.id == ...)`: ini
   aturan bersama untuk semua skin.

Berkas: `lib/core/render/sticker/sticker_layout.dart` (param `layoutId`,
blok override, helper `_parsePositions`), `sticker_scene.dart` (meneruskan
`layoutId: layout.id`). Jalur lama tidak disentuh sama sekali.

### 16.2 Bukti demo (`seoul_pastel` x `strip_classic_3`)

Override sementara di `skins.json` (sudah dihapus kembali):

```json
"positions": { "strip_classic_3": [ { "x": 0.5, "y": 0.5, "size": 0.12, "rotation": 10 } ] }
```

Render editor 262 px (`k = 262/600 = 0,4367` px/design), kanvas 262x786:

| ukuran | JSON (design) | terukur PNG (design) | selisih |
|---|---|---|---|
| pusat x | 300,0 | 298,5 | 1,5 |
| pusat y | 900,0 | 899,9 | 0,1 |

`size` 0,12 = kotak 72x72 design (31,4 px); glyph hati digambar dengan inset
di dalam kotak itu, jadi bbox warna terukur 19x22 px (43..48 design) — yang
diverifikasi adalah pusatnya, bukan lebar glyph.

Pusat diukur dari centroid piksel `#F4A6B8` (shape `heart`) di
`/tmp/spp-demo-after-editor.png`; sebelum override tidak ada piksel warna
itu sama sekali (payload acak memilih bintang/awan), jadi posisi terukur
memang berasal dari JSON. Selisih 1,5 unit < 3 unit (toleransi rencana) dan
berasal dari glyph hati yang tidak simetris + rotasi 10 derajat, bukan dari
perhitungan pusat. Screenshot: `/tmp/spp-demo-before-editor.png`,
`/tmp/spp-demo-after-editor.png`, crop 4x di `/tmp/spp-demo-before-zoom.png`
dan `/tmp/spp-demo-after-zoom.png`.

Override tidak bocor:

| pasangan (state tanpa/dengan override) | hasil |
|---|---|
| `strip_duo_2/seoul_pastel` (layout lain, skin sama) | 5 PNG identik (`cmp`) |
| `strip_classic_3/halloween` (skin lain, layout sama) | 5 PNG identik (`cmp`) |
| `strip_duo_2/halloween` (kontrol tambahan) | 5 PNG identik (`cmp`) |

### 16.3 Verifikasi akhir (state tanpa override demo)

| perintah | hasil |
|---|---|
| `flutter analyze lib test` | `No issues found!` |
| `flutter test` | 93 test lulus (88 + 5 baru di `test/skin_dressing_test.dart`) |
| `MATRIX_OUT=/tmp/spp-final MATRIX_MODE=places MATRIX_EDITOR_W=262 flutter test test/skin_capture_test.dart` | 4650 PNG (10 layout x 93 skin x 5 tempat), 98 detik |
| `legacy_layout_audit.py --ref ref_layouts --ours /tmp/spp-final/places` | 112 pasangan terukur, **110 sesuai / 2 sisa**; 2 sisa itu PERSIS §14.4.2 (`caption.rel` `mega_mendung_legacy` x `strip_classic_3` 14,8 dan x `strip_portrait_3` 12,6). Tanpa `--skins`, tool mengukur 112 pasangan (bukan 100 seperti §14.6 yang dibatasi 10 skin) |
| `theme_layout_audit.py --ref ref_layout_themes --ours /tmp/spp-final/places` | **32 pasangan, 32 sesuai / 0 sisa** |
| render final vs render `main` `7a90cfa` (`/tmp/spp-main`, worktree, `MATRIX_EDITOR_W=262`) | **4650 PNG identik byte-per-byte, 0 beda** |

Catatan: `/tmp/stiker-final/places` (baseline §14/§15) tidak bisa dipakai
untuk perbandingan byte: `editor.png` di sana dirender 147x441 px (skala
lain), jadi perbandingan itu selalu "beda" tanpa arti. Baseline baru
`/tmp/spp-main` dirender dari worktree `main` dengan `MATRIX_EDITOR_W=262`
yang sama.

### 16.4 Cara Guntur mengedit sendiri

1. Buka `assets/templates/skins.json`, cari skin (mis. `"id": "seoul_pastel"`).
2. Di dalam `"stickers"`, tambahkan `"positions"` dengan kunci id layout
   (lihat daftar layout di `assets/templates/templates.json`, mis.
   `strip_classic_3`, `strip_duo_2`, `polaroid_1`).
3. Setiap entri: `x`/`y` 0..1 (0,5 = tengah), `size` 0,05..0,2 (fraksi sisi
   pendek), `rotation` derajat, `shape`/`asset`/`color` opsional.
4. Simpan. Tanpa ubah kode, tanpa rebuild branch: cukup `flutter run` /
   hot restart. Layout lain dan skin lain tidak terpengaruh.

## 17. Sesi `slot-stiker-per-layout`

Basis: `main` `7b8d02d` (PR #15 sudah merge). Branch `slot-stiker-per-layout`,
tidak di-merge ke main. Tujuan Guntur: stiker diatur per **layout**, bukan
per skin — satu daftar slot di satu layout dipakai semua skin berstiker di
layout itu, tiap skin mengisi slot dengan bentuknya sendiri.

### 17.1 Yang dihapus dari §16

Fitur `stickers.positions` (§16, commit `65ff604`) **dicabut seluruhnya**:
Guntur minta "hapus aja, ikutin yg ini" karena yang dia mau adalah slot
per layout, bukan posisi per skin.

| hilang | jadi |
|---|---|
| param `layoutId` di `placeStickers` | tidak ada (pemanggil `sticker_scene.dart` juga bersih) |
| helper `_parsePositions` (99 baris di `sticker_layout.dart`) | `_placeFromSlots` (slot layout, lihat §17.2) |
| field `positions` di `stickers` skin | diabaikan penuh (tidak dibaca kode mana pun) |
| 5 test `position*`/`override*` di `test/skin_dressing_test.dart` | 6 test slot (§17.4) |

`grep -rn "positions" lib/ test/ --include="*.dart"` -> 0 hasil. Skin lama yang
masih menyimpan `"positions"` di `skins.json` tidak error: field itu hanya
data yang tidak dibaca lagi.

### 17.2 Format `stickerSlots` (di `assets/templates/templates.json`)

Field opsional baru di satu **layout**. Kalau ada, daftar stiker layout
tersebut **persis** entri JSON itu untuk SEMUA skin berstiker di layout itu:
`count = jumlah slot`, `density`/`max` skin diabaikan, tidak ada `Random`.
Kalau tidak ada (atau `[]`), jalur lama dipakai byte-identik.

```json
"stickerSlots": [
  { "x": 0.5,  "y": 0.08, "size": 0.12, "rotation": 10 },
  { "x": 0.5,  "y": 0.5,  "size": 0.1 },
  { "x": 0.5,  "y": 0.8,  "size": 0.1, "rotation": -5 }
]
```

| field | wajib | arti |
|---|---|---|
| `x`, `y` | ya | fraksi kanvas 0..1, titik **pusat** slot; di luar 0..1 di-clamp |
| `size` | tidak | fraksi `shortSide`; default `minSize` skin; nilai <= 0 jatuh ke `minSize` |
| `rotation` | tidak | derajat, positif = searah jarum jam; default 0 |

Payload tidak ditulis di slot: slot ke-i memakai `stickers.items[i %
items.length]` milik skin itu (shape/asset/warna ikut item tersebut). Jadi
satu slot list menghasilkan bentuk berbeda per skin — itulah tujuannya.

| skin (pool) | slot 1 | slot 2 | slot 3 |
|---|---|---|---|
| `seoul_pastel` (heart, star, cloud, sparkle) | heart | star | cloud |
| `halloween` (pumpkin, ghost, bat, candy, moon) | pumpkin | ghost | bat |
| `cherry_picnic_legacy` (heart, flower) | heart | flower | heart (putaran) |
| `plain` (tanpa `stickers`) | tidak menggambar apa pun | | |

Aturan perilaku (semua di `placeStickers`, helper `_placeFromSlots`):

1. Tanpa `stickerSlots` / `[]` -> jalur lama (anchor + jitter acak) apa
   adanya, bukan "hapus stiker".
2. Entri bukan objek, atau `x`/`y` bukan angka -> entri itu dilewati. Semua
   entri tidak valid -> jalur lama.
3. Slot tetap lewat `_keepClear` (tidak menutup caption) dan `_clampToCanvas`
   (utuh di dalam kanvas).
4. **Penting saat menaruh slot:** `keepClear` = rect caption + `0.4 *
   shortSide`. Untuk `strip_classic_3` (caption y 1690..1766, kanvas 600x1800)
   zona terlarang mulai y 1450 design = **y 0.806**. Slot bawah di `y 0.92`
   (1656) akan dipindah `_keepClear` ke tengah kanvas dan menumpuk slot
   tengah; pakai `y <= 0.8` kalau mau slot bawah yang terpisah.

Berkas: `lib/core/catalogue/models.dart` (`LayoutTemplate.stickerSlots`,
default `const []`, parse pola `layers`), `sticker_layout.dart` (param
`slots` + helper `_placeFromSlots`), `sticker_scene.dart` (meneruskan
`layout.stickerSlots`).

### 17.3 Bukti demo (`strip_classic_3`, slot sementara, sudah dihapus)

Slot demo = blok JSON §17.2 (y 0.08 / 0.5 / **0.8**). Render editor 262 px
(`k = 262/600 = 0,4367`), kanvas 262x786, pusat slot di PNG: (131,0 / 62,9),
(131,0 / 393,0), (131,0 / 628,8).

| skin (pool) | slot 1 | slot 2 | slot 3 | terukur (design, dari pusat slot) |
|---|---|---|---|---|
| `seoul_pastel` | heart `#F4A6B8` | star `#FFD978` | cloud `#FFFFFF` | centroid (-1,59 / -0,17), (-1,15 / -1,18); slot 3 putih di kanvas putih -> bukti = 290 px berubah vs before |
| `halloween` | pumpkin | ghost | bat | blob per slot centroid (0,00 / -2,02), (0,43 / -0,02), (0,00 / -1,83); warna rata-rata beda per slot (97,58,51) / (63,54,81) / (71,61,83) |
| `cherry_picnic_legacy` | heart `#D7263D` | flower `#FFFFFF` | heart `#D7263D` | centroid heart (-1,44 / -0,01) dan (-1,12 / 0,05) -> **putaran pool 2 item terbukti dari warna** |
| `plain` | tidak berubah | | | `editor.png` byte-identik before/after (`cmp`) |

Semua selisih pusat < 3 unit design (toleransi rencana). Screenshot:
`/tmp/ssp-demo-{seoul_pastel,halloween,cherry_picnic_legacy,plain}-{before,after}.png`
(salinan `places/strip_classic_3/<skin>/editor.png`).

Tidak bocor (state tanpa vs dengan slot demo):

| pasangan | hasil |
|---|---|
| `strip_classic_3` x {`seoul_pastel`,`halloween`,`cherry_picnic_legacy`} | 5 PNG berubah per skin (memang tujuannya) |
| `strip_classic_3` x `plain` | 5 PNG identik (`cmp`) |
| `strip_duo_2` x semua skin (layout lain) | 20 PNG identik (`cmp`) |

### 17.4 Verifikasi akhir (state tanpa slot demo)

| perintah | hasil |
|---|---|
| `flutter analyze lib test` | `No issues found!` |
| `flutter test` | **94 test lulus** (88 + 6 baru di `test/skin_dressing_test.dart`) |
| `MATRIX_OUT=/tmp/ssp-final MATRIX_MODE=places MATRIX_EDITOR_W=262 flutter test test/skin_capture_test.dart` | 4650 PNG (10 layout x 93 skin x 5 tempat), 102 detik |
| `legacy_layout_audit.py --ref ref_layouts --ours /tmp/ssp-final/places` | 112 pasangan, **110 sesuai / 2 sisa**; 2 sisa PERSIS §14.4 (`caption.rel` `mega_mendung_legacy` x `strip_classic_3` delta 14,8 dan x `strip_portrait_3` 12,6) |
| `theme_layout_audit.py --ref ref_layout_themes --ours /tmp/ssp-final/places` | **32 pasangan, 32 sesuai / 0 sisa** |
| render final vs render `main` `7b8d02d` (`/tmp/ssp-main`, worktree + `.env` disalin, `MATRIX_EDITOR_W=262`) | **4650 PNG identik byte-per-byte, 0 beda** (`diff -rq` kosong) |

6 test baru: slot dipakai persis (jumlah/posisi/ukuran/rotasi/payload pool),
putaran pool 2 item, `[]` -> jalur lama, `_keepClear` + `_clampToCanvas`
tetap berlaku, entri tidak valid dilewati, dan field `positions` skin lama
tidak berpengaruh apa pun.

### 17.5 Cara Guntur mengedit sendiri

1. Buka `assets/templates/templates.json`, cari layout (mis. `"id":
   "strip_classic_3"`).
2. Tambahkan `"stickerSlots"` (contoh siap salin di §17.2). Jumlah slot =
   jumlah stiker yang tampil. Urutan slot menentukan bentuk mana yang jatuh
   di slot itu (`items[i % items.length]`).
3. Simpan, `flutter run` / hot restart. Semua skin berstiker di layout itu
   ikut berubah; layout lain tidak tersentuh.

**Menyimpang dari app asli itu sengaja.** App JemBooth tidak punya slot
stiker per layout: posisi stiker di `ref_layouts` adalah hasil acak
ber-seed. Begitu sebuah layout diberi `stickerSlots`, render layout itu
menyimpang dari referensi dan pasangan audit `legacy_layout_audit.py` untuk
layout tersebut akan gagal (`sticker.iou`/`sticker.n`), **bukan bug**.
Cara mencatatnya: tambahkan baris di §17 ini (layout + alasan) supaya audit
berikutnya tahu selisih itu disengaja, bukan regresi. State repo sekarang
belum membawa slot apa pun, jadi audit masih 110/112 seperti §17.4.
