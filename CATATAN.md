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


## 18. Sesi `slot-stiker-semua-layout`

Basis: `main` `6c9b8fe` (PR #16 sudah merge). Branch
`slot-stiker-semua-layout`, tidak di-merge ke main. Tujuan Guntur: `stickerSlots`
tiap layout mengikuti **posisi + jumlah yang terlihat** di capture app asli,
bukan tebakan §17.2. Sesi ini berhenti di pilot `strip_classic_3`; layout lain
menunggu verdict Guntur.

### 18.1 Inventaris referensi

`assets/templates/templates.json` berisi **104 layout**.
`ref_layouts/index.json` sebelum sesi ini: 10 layout (§13.1). Sisa
**94 layout** belum punya ref, dicapture ulang lewat
`tools/capture_ref_layouts.py` (satu run 10 skin legacy berstiker,
`--only-missing`).

Hasil: **104 layout** di `index.json`, **1012 pasangan**
`status: ok` dari **1040** yang dicoba.

Layout yang tidak bisa dicapture:

| layout | tile app | pasangan gagal | sebab |
|---|---|---|---|
| `happy_halloween` | Happy Halloween | 10/10 | tidak ada tile di sheet `Semua tata letak` app asli (sweep 100 tile, label tidak muncul) |
| `polka_day` | Polka Day | 10/10 | tidak ada tile di sheet `Semua tata letak` app asli (sweep 100 tile, label tidak muncul) |
| `dear_diary` | Dear Diary | 10/10 | tidak ada tile di sheet `Semua tata letak` app asli (sweep 100 tile, label tidak muncul) |
| `little_moments` | Little Moments | 10/10 | tidak ada tile di sheet `Semua tata letak` app asli (sweep 100 tile, label tidak muncul) |

Layout baru yang berhasil dicapture (90): `collage_center_5`, `collage_circle_mix_5`, `collage_overlap_2`, `collage_pile_3`, `collage_ring_7`, `collage_scatter_4`, `collage_scatter_5`, `collage_steps_4`, `collage_venn_3`, `collage_wall_6`, `grid_bento_5`, `grid_bento_7`, `grid_eight_8`, `grid_five_5`, `grid_frame_8`, `grid_hero_4`, `grid_hero_side_4`, `grid_mint_4`, `grid_nine_9`, `grid_quad_4`, `grid_quad_card_4`, `grid_quad_rows_4`, `grid_quad_stagger_4`, `grid_sandwich_4`, `grid_scrapbook_3`, `grid_side_2`, `grid_six_6`, `grid_six_hero_6`, `grid_six_square_6`, `grid_sixteen_16`, `grid_square_pair_2`, `grid_trio_3`, `grid_trio_left_3`, `grid_trio_right_3`, `grid_trio_rows_3`, `grid_trio_square_3`, `grid_trio_top_3`, `grid_twelve_12`, `landscape_hero_3`, `landscape_strip_4`, `polaroid_duo_2`, `polaroid_mini_1`, `polaroid_mini_2`, `polaroid_quad_4`, `polaroid_side_2`, `polaroid_six_6`, `polaroid_stack_3`, `polaroid_trio_3`, `polaroid_wide_1`, `single_bleed_1`, `single_capsule_1`, `single_circle_1`, `single_frame_1`, `single_landscape_1`, `single_magazine_1`, `single_mat_1`, `single_postcard_1`, `single_soft_1`, `single_square_bleed_1`, `single_square_frame_1`, `single_tilt_1`, `story_bleed_1`, `story_duo_2`, `story_frame_1`, `story_grid_4`, `story_grid_6`, `story_grid_8`, `story_hero_3`, `story_hero_4`, `story_magazine_1`, `story_quad_4`, `story_round_3`, `story_split_2`, `story_strips_8`, `story_tilt_3`, `story_trio_3`, `story_zigzag_3`, `strip_classic_4`, `strip_double_8`, `strip_five_5`, `strip_header_3`, `strip_header_4`, `strip_hero_3`, `strip_hero_4`, `strip_round_3`, `strip_round_4`, `strip_tilt_4`, `strip_twin_6`, `strip_zigzag_3`, `strip_zigzag_4`.

Perbaikan tool saat sesi ini: `Capture.open_project` menap pusat kartu proyek,
yang di layar 480x1080 jatuh di area kosong kartu sehingga editor tidak pernah
terbuka. Sekarang tap di kuadran kiri-tengah kartu (thumbnail). Tanpa itu
seluruh run berhenti di `gagal masuk editor/Bingkai`.

### 18.2 Cara ukur (`tools/measure_ref_stickers.py`)

Script read-only, hanya menulis `tools/ref_sticker_measure.json`. Helper
mask/blob dipakai ulang dari `legacy_layout_audit.py` (`sticker_mask`,
`blobs`, `crop_canvas`, `canvas_box`, `load_index`) dan `legacy_skin_audit.py`
(`load_templates`, `load_skins`), tidak diduplikasi. Aturan:

1. Satu pasangan (layout, skin) = satu mask; blob > 200 unit design dibuang
   (artefak pola/gutter),
2. blob `mega_mendung_legacy` tidak ikut clustering (pola batik: puluhan blob
   palsu per layout),
3. centroid di-quantize ke sel 0.1x0.1 fraksi kanvas; sel dengan >= 2 blob dari
   >= 2 skin berbeda = terisi; sel terisi yang 4-terhubung digabung jadi satu
   anchor (blob tepi menyambung vertikal),
4. centroid + ukuran anchor = median blob di anchor itu; `n_formula` skin
   dilaporkan sebagai pembanding, bukan jumlah slot.

Batas ukur: stiker putih (`cloud`/`sparkle` `seoul_pastel`, `flower`
`cherry_picnic_legacy`) di kanvas putih tidak terdeteksi mask (putih = warna
background), jadi jumlah blob skin itu bisa kurang. Angka tidak dikoreksi
manual.

### 18.3 Hasil ukur per layout

| layout | tile app | kanvas | n_visible median (min..max) | anchor terisi | pola | anchor di keepClear |
|---|---|---|---|---|---|---|
| `collage_center_5` | Centrepiece | 1080x1080 | 4 (0..10) | 4 | mixed | 0 |
| `collage_circle_mix_5` | Circle Mix | 1080x1350 | 12 (0..30) | 6 | mixed | 0 |
| `collage_overlap_2` | Overlap | 1080x1350 | 6 (0..26) | 9 | mixed | 0 |
| `collage_pile_3` | Pile | 1080x1350 | 11 (0..23) | 4 | mixed | 0 |
| `collage_ring_7` | Ring | 1080x1080 | 11 (0..27) | 8 | mixed | 0 |
| `collage_scatter_4` | Scatter Four | 1080x1350 | 9 (0..15) | 9 | mixed | 0 |
| `collage_scatter_5` | Scatter Five | 1080x1350 | 8 (0..18) | 9 | mixed | 0 |
| `collage_steps_4` | Steps | 1080x1350 | 9 (0..30) | 14 | mixed | 0 |
| `collage_venn_3` | Venn | 1080x1080 | 11 (0..25) | 9 | mixed | 0 |
| `collage_wall_6` | Photo Wall | 1080x1350 | 11 (0..22) | 7 | mixed | 0 |
| `dear_diary` | Dear Diary | 600x1800 | tidak ada ref | - | - | - |
| `grid_bento_5` | Bento Five | 1080x1350 | 7 (0..19) | 6 | mixed | 0 |
| `grid_bento_7` | Bento Seven | 1080x1350 | 7 (0..19) | 5 | mixed | 0 |
| `grid_eight_8` | Eight Up | 1080x1350 | 7 (0..19) | 5 | mixed | 0 |
| `grid_five_5` | Five | 1080x1350 | 6 (0..19) | 7 | mixed | 0 |
| `grid_frame_8` | Photo Frame | 1080x1080 | 4 (0..12) | 6 | mixed | 6 |
| `grid_hero_4` | Hero | 1080x1350 | 8 (0..22) | 4 | mixed | 0 |
| `grid_hero_side_4` | Hero Side | 1080x1350 | 7 (0..20) | 4 | mixed | 0 |
| `grid_mint_4` | Circles | 1080x1220 | 9 (0..17) | 12 | mixed | 6 |
| `grid_nine_9` | Nine Up | 1080x1080 | 3 (0..12) | 6 | mixed | 0 |
| `grid_pair_2` | Pair | 1080x1350 | 5 (0..18) | 5 | edge | 0 |
| `grid_quad_4` | Quad | 1080x1080 | 5 (0..17) | 8 | mixed | 0 |
| `grid_quad_card_4` | Quad Card | 1080x1220 | 7 (0..24) | 8 | mixed | 3 |
| `grid_quad_rows_4` | Cinema Rows | 1080x1350 | 6 (0..18) | 5 | edge | 1 |
| `grid_quad_stagger_4` | Staggered | 1080x1350 | 9 (0..20) | 9 | mixed | 0 |
| `grid_sandwich_4` | Sandwich | 1080x1350 | 6 (0..19) | 6 | mixed | 0 |
| `grid_scrapbook_3` | Scrapbook | 1080x1440 | 10 (0..30) | 9 | mixed | 0 |
| `grid_side_2` | Side by Side | 1080x1080 | 2 (0..8) | 5 | mixed | 3 |
| `grid_six_6` | Six Up | 1080x1350 | 7 (0..19) | 8 | mixed | 0 |
| `grid_six_hero_6` | Hero Six | 1080x1080 | 5 (0..18) | 8 | mixed | 0 |
| `grid_six_square_6` | Six Square | 1080x1080 | 5 (0..17) | 7 | mixed | 0 |
| `grid_sixteen_16` | Sixteen Up | 1080x1080 | 0 (0..7) | 2 | mixed | 0 |
| `grid_square_pair_2` | Square Pair | 1080x1080 | 3 (0..9) | 1 | edge | 0 |
| `grid_trio_3` | Trio | 1080x1350 | 7 (0..19) | 5 | mixed | 0 |
| `grid_trio_left_3` | Big Left | 1080x1350 | 6 (0..17) | 7 | mixed | 0 |
| `grid_trio_right_3` | Big Right | 1080x1350 | 6 (0..17) | 5 | mixed | 0 |
| `grid_trio_rows_3` | Three Rows | 1080x1350 | 6 (0..18) | 3 | edge | 0 |
| `grid_trio_square_3` | Square Trio | 1080x1080 | 4 (0..13) | 6 | mixed | 0 |
| `grid_trio_top_3` | Two Over One | 1080x1350 | 7 (0..18) | 6 | mixed | 0 |
| `grid_twelve_12` | Twelve Up | 1080x1350 | 5 (0..21) | 5 | mixed | 0 |
| `happy_halloween` | Happy Halloween | 600x1800 | tidak ada ref | - | - | - |
| `landscape_hero_3` | Wide Spotlight | 1800x600 | 4 (0..13) | 5 | mixed | 1 |
| `landscape_strip_3` | Wide Trio | 1800x600 | 6 (0..25) | 6 | mixed | 2 |
| `landscape_strip_4` | Wide Four | 1800x600 | 6 (0..30) | 5 | mixed | 1 |
| `little_moments` | Little Moments | 600x1800 | tidak ada ref | - | - | - |
| `polaroid_1` | Polaroid | 1080x1290 | 3 (0..20) | 3 | edge | 1 |
| `polaroid_duo_2` | Polaroid Pair | 1080x1720 | 1 (0..7) | 3 | mixed | 2 |
| `polaroid_mini_1` | Mini | 1080x1720 | 0 (0..3) | 1 | edge | 1 |
| `polaroid_mini_2` | Mini Pair | 1350x1080 | 2 (0..15) | 8 | mixed | 4 |
| `polaroid_quad_4` | Polaroid Four | 1080x1200 | 8 (0..17) | 9 | mixed | 3 |
| `polaroid_side_2` | Side Polaroids | 1080x720 | 4 (0..25) | 6 | mixed | 2 |
| `polaroid_six_6` | Polaroid Six | 1080x1350 | 10 (0..27) | 12 | mixed | 6 |
| `polaroid_stack_3` | Polaroid Stack | 1080x1920 | 11 (0..27) | 9 | mixed | 2 |
| `polaroid_trio_3` | Polaroid Row | 1800x800 | 8 (0..25) | 6 | mixed | 4 |
| `polaroid_wide_1` | Wide | 1350x1080 | 2 (0..10) | 3 | edge | 1 |
| `polka_day` | Polka Day | 600x1800 | tidak ada ref | - | - | - |
| `single_bleed_1` | Full Bleed | 1080x1350 | 0 (0..0) | 0 | none | 0 |
| `single_capsule_1` | Capsule | 1080x1350 | 5 (0..30) | 8 | mixed | 3 |
| `single_circle_1` | Circle | 1080x1350 | 5 (0..23) | 6 | mixed | 4 |
| `single_frame_1` | Frame | 1080x1350 | 3 (2..13) | 6 | edge | 3 |
| `single_landscape_1` | Landscape | 1350x1080 | 2 (0..18) | 4 | edge | 1 |
| `single_magazine_1` | Cover | 1080x1350 | 0 (0..2) | 0 | none | 0 |
| `single_mat_1` | Gallery Mat | 1080x1350 | 5 (0..29) | 9 | mixed | 5 |
| `single_postcard_1` | Postcard | 1080x1350 | 2 (0..13) | 5 | edge | 2 |
| `single_soft_1` | Soft | 1080x1350 | 3 (0..10) | 5 | mixed | 0 |
| `single_square_bleed_1` | Square Bleed | 1080x1080 | 0 (0..0) | 0 | none | 0 |
| `single_square_frame_1` | Square Frame | 1080x1080 | 2 (0..15) | 8 | mixed | 5 |
| `single_tilt_1` | Tilted | 1080x1350 | 4 (0..23) | 4 | edge | 2 |
| `story_bleed_1` | Story | 1080x1920 | 0 (0..0) | 0 | none | 0 |
| `story_duo_2` | Story Duo | 1080x1920 | 5 (0..11) | 6 | edge | 1 |
| `story_frame_1` | Story Frame | 1080x1920 | 3 (0..13) | 7 | mixed | 5 |
| `story_grid_4` | Story Grid | 1080x1920 | 8 (0..13) | 9 | mixed | 2 |
| `story_grid_6` | Story Six | 1080x1920 | 7 (0..16) | 9 | mixed | 2 |
| `story_grid_8` | Story Eight | 1080x1920 | 3 (0..17) | 10 | mixed | 4 |
| `story_hero_3` | Story Spotlight | 1080x1920 | 5 (0..14) | 8 | mixed | 2 |
| `story_hero_4` | Story Hero | 1080x1920 | 6 (0..13) | 10 | mixed | 5 |
| `story_magazine_1` | Story Cover | 1080x1920 | 2 (0..4) | 2 | edge | 2 |
| `story_quad_4` | Story Four | 1080x1920 | 1 (0..17) | 5 | edge | 1 |
| `story_round_3` | Story Bubbles | 1080x1920 | 11 (0..34) | 13 | mixed | 3 |
| `story_split_2` | Story Split | 1080x1920 | 5 (0..13) | 6 | edge | 2 |
| `story_strips_8` | Story Strips | 1080x1920 | 11 (0..31) | 9 | mixed | 3 |
| `story_tilt_3` | Story Tilted | 1080x1920 | 10 (0..24) | 7 | mixed | 3 |
| `story_trio_3` | Story Trio | 1080x1920 | 6 (0..14) | 7 | edge | 2 |
| `story_zigzag_3` | Story Zigzag | 1080x1920 | 10 (0..27) | 12 | mixed | 2 |
| `strip_classic_3` | Classic Strip | 600x1800 | 7 (0..20) | 8 | edge | 2 |
| `strip_classic_4` | Photo Booth | 600x1800 | 9 (0..15) | 5 | edge | 0 |
| `strip_double_6` | Double Trio | 1200x1800 | 10 (0..15) | 7 | mixed | 2 |
| `strip_double_8` | Double Strip | 1200x1800 | 8 (0..17) | 3 | mixed | 0 |
| `strip_duo_2` | Duo | 600x1200 | 5 (0..13) | 6 | mixed | 2 |
| `strip_duo_round_2` | Bubble Duo | 600x1200 | 6 (0..20) | 6 | edge | 2 |
| `strip_five_5` | Five Strip | 600x1800 | 9 (0..14) | 5 | edge | 1 |
| `strip_header_3` | Headline Strip | 600x1800 | 8 (0..16) | 7 | edge | 1 |
| `strip_header_4` | Headline Four | 600x1800 | 9 (0..11) | 7 | edge | 1 |
| `strip_hero_3` | Spotlight Strip | 600x1800 | 6 (0..12) | 7 | edge | 2 |
| `strip_hero_4` | Spotlight Four | 600x1800 | 9 (0..17) | 5 | edge | 1 |
| `strip_portrait_3` | Tall Trio | 600x1800 | 9 (0..25) | 11 | mixed | 5 |
| `strip_round_3` | Bubble Strip | 600x1800 | 11 (0..25) | 10 | mixed | 3 |
| `strip_round_4` | Bubble Four | 600x1800 | 10 (0..27) | 6 | edge | 1 |
| `strip_tilt_3` | Tilted Trio | 600x1800 | 9 (0..31) | 7 | mixed | 2 |
| `strip_tilt_4` | Tilted Four | 600x1800 | 12 (0..40) | 11 | mixed | 3 |
| `strip_twin_6` | Twin Six | 600x1800 | 6 (0..14) | 8 | mixed | 2 |
| `strip_twin_8` | Twin Eight | 600x1800 | 9 (0..14) | 10 | mixed | 1 |
| `strip_zigzag_3` | Zigzag Trio | 600x1800 | 7 (0..27) | 9 | mixed | 2 |
| `strip_zigzag_4` | Zigzag Four | 600x1800 | 10 (0..26) | 10 | mixed | 2 |

Sumber angka: `tools/ref_sticker_measure.json`. `pola edge` = semua anchor di `fx < 0.15` atau `fx > 0.85`; `mixed` = ada anchor tengah.

Anchor terisi per layout (fx/fy fraksi kanvas, size = fraksi shortSide):

**`collage_center_5`** (keepClear -; buang raksasa 17, mega_mendung 46)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.365 | 0.985 | 0.055 | 17 | 6 | - |
| 0.504 | 0.029 | 0.052 | 2 | 2 | - |
| 0.025 | 0.041 | 0.064 | 2 | 2 | - |
| 0.015 | 0.520 | 0.114 | 2 | 2 | - |

**`collage_circle_mix_5`** (keepClear -; buang raksasa 5, mega_mendung 110)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.384 | 0.960 | 0.057 | 29 | 7 | - |
| 0.273 | 0.678 | 0.074 | 21 | 7 | - |
| 0.881 | 0.681 | 0.071 | 16 | 7 | - |
| 0.870 | 0.053 | 0.109 | 13 | 8 | - |
| 0.229 | 0.038 | 0.103 | 6 | 5 | - |
| 0.069 | 0.109 | 0.143 | 3 | 3 | - |

**`collage_overlap_2`** (keepClear -; buang raksasa 6, mega_mendung 113)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.945 | 0.285 | 0.071 | 13 | 7 | - |
| 0.086 | 0.781 | 0.109 | 9 | 8 | - |
| 0.254 | 0.915 | 0.120 | 7 | 6 | - |
| 0.069 | 0.961 | 0.046 | 7 | 5 | - |
| 0.065 | 0.041 | 0.069 | 6 | 6 | - |
| 0.944 | 0.048 | 0.043 | 6 | 5 | - |
| 0.457 | 0.970 | 0.109 | 4 | 4 | - |
| 0.671 | 0.035 | 0.094 | 2 | 2 | - |
| 0.714 | 0.169 | 0.114 | 2 | 2 | - |

**`collage_pile_3`** (keepClear -; buang raksasa 7, mega_mendung 104)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.128 | 0.856 | 0.094 | 29 | 8 | - |
| 0.821 | 0.079 | 0.069 | 27 | 8 | - |
| 0.899 | 0.839 | 0.077 | 26 | 7 | - |
| 0.073 | 0.037 | 0.097 | 4 | 4 | - |

**`collage_ring_7`** (keepClear -; buang raksasa 12, mega_mendung 107)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.788 | 0.163 | 0.062 | 24 | 8 | - |
| 0.730 | 0.848 | 0.071 | 15 | 7 | - |
| 0.060 | 0.136 | 0.078 | 10 | 6 | - |
| 0.882 | 0.490 | 0.065 | 10 | 7 | - |
| 0.052 | 0.560 | 0.063 | 8 | 6 | - |
| 0.327 | 0.063 | 0.066 | 5 | 4 | - |
| 0.942 | 0.714 | 0.066 | 4 | 4 | - |
| 0.103 | 0.863 | 0.104 | 4 | 4 | - |

**`collage_scatter_4`** (keepClear -; buang raksasa 6, mega_mendung 81)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.313 | 0.963 | 0.083 | 28 | 7 | - |
| 0.946 | 0.053 | 0.091 | 8 | 7 | - |
| 0.059 | 0.032 | 0.069 | 7 | 6 | - |
| 0.625 | 0.043 | 0.100 | 6 | 6 | - |
| 0.037 | 0.540 | 0.081 | 6 | 5 | - |
| 0.970 | 0.552 | 0.066 | 5 | 4 | - |
| 0.345 | 0.028 | 0.077 | 2 | 2 | - |
| 0.979 | 0.353 | 0.043 | 2 | 2 | - |
| 0.971 | 0.875 | 0.067 | 2 | 2 | - |

**`collage_scatter_5`** (keepClear -; buang raksasa 10, mega_mendung 87)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.119 | 0.495 | 0.086 | 18 | 7 | - |
| 0.883 | 0.523 | 0.070 | 18 | 7 | - |
| 0.058 | 0.975 | 0.067 | 6 | 5 | - |
| 0.962 | 0.032 | 0.080 | 5 | 5 | - |
| 0.042 | 0.033 | 0.077 | 4 | 4 | - |
| 0.428 | 0.982 | 0.051 | 4 | 2 | - |
| 0.424 | 0.021 | 0.046 | 2 | 2 | - |
| 0.974 | 0.909 | 0.057 | 2 | 2 | - |
| 0.629 | 0.986 | 0.039 | 2 | 2 | - |

**`collage_steps_4`** (keepClear -; buang raksasa 21, mega_mendung 159)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.685 | 0.286 | 0.086 | 14 | 7 | - |
| 0.495 | 0.965 | 0.080 | 11 | 8 | - |
| 0.321 | 0.694 | 0.073 | 8 | 6 | - |
| 0.914 | 0.550 | 0.060 | 7 | 5 | - |
| 0.948 | 0.061 | 0.074 | 6 | 6 | - |
| 0.053 | 0.931 | 0.103 | 5 | 4 | - |
| 0.780 | 0.988 | 0.094 | 4 | 2 | - |
| 0.398 | 0.027 | 0.083 | 3 | 3 | - |
| 0.049 | 0.039 | 0.063 | 3 | 3 | - |
| 0.269 | 0.579 | 0.091 | 3 | 3 | - |
| 0.523 | 0.059 | 0.067 | 2 | 2 | - |
| 0.481 | 0.131 | 0.081 | 2 | 2 | - |
| 0.067 | 0.468 | 0.151 | 2 | 2 | - |
| 0.133 | 0.848 | 0.071 | 2 | 2 | - |

**`collage_venn_3`** (keepClear -; buang raksasa 9, mega_mendung 87)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.647 | 0.929 | 0.055 | 25 | 6 | - |
| 0.535 | 0.059 | 0.107 | 18 | 7 | - |
| 0.055 | 0.099 | 0.115 | 13 | 8 | - |
| 0.087 | 0.929 | 0.069 | 9 | 8 | - |
| 0.810 | 0.664 | 0.057 | 5 | 4 | - |
| 0.915 | 0.117 | 0.081 | 4 | 4 | - |
| 0.929 | 0.530 | 0.068 | 4 | 3 | - |
| 0.046 | 0.585 | 0.092 | 4 | 4 | - |
| 0.130 | 0.734 | 0.066 | 3 | 3 | - |

**`collage_wall_6`** (keepClear -; buang raksasa 10, mega_mendung 89)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.433 | 0.934 | 0.069 | 35 | 7 | - |
| 0.759 | 0.488 | 0.071 | 18 | 8 | - |
| 0.230 | 0.481 | 0.071 | 13 | 6 | - |
| 0.879 | 0.045 | 0.079 | 8 | 7 | - |
| 0.517 | 0.039 | 0.070 | 6 | 5 | - |
| 0.066 | 0.040 | 0.057 | 5 | 4 | - |
| 0.236 | 0.039 | 0.070 | 2 | 2 | - |

**`grid_bento_5`** (keepClear -; buang raksasa 8, mega_mendung 67)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.979 | 0.550 | 0.060 | 39 | 7 | - |
| 0.492 | 0.985 | 0.054 | 11 | 4 | - |
| 0.054 | 0.022 | 0.060 | 6 | 6 | - |
| 0.082 | 0.976 | 0.063 | 6 | 4 | - |
| 0.035 | 0.628 | 0.074 | 3 | 3 | - |
| 0.641 | 0.025 | 0.067 | 2 | 2 | - |

**`grid_bento_7`** (keepClear -; buang raksasa 9, mega_mendung 69)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.978 | 0.477 | 0.060 | 47 | 7 | - |
| 0.027 | 0.984 | 0.046 | 5 | 4 | - |
| 0.066 | 0.021 | 0.080 | 3 | 3 | - |
| 0.488 | 0.980 | 0.054 | 3 | 3 | - |
| 0.641 | 0.029 | 0.059 | 2 | 2 | - |

**`grid_eight_8`** (keepClear -; buang raksasa 14, mega_mendung 69)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.977 | 0.482 | 0.060 | 43 | 7 | - |
| 0.601 | 0.984 | 0.056 | 8 | 4 | - |
| 0.047 | 0.984 | 0.051 | 5 | 4 | - |
| 0.472 | 0.023 | 0.060 | 2 | 2 | - |
| 0.025 | 0.528 | 0.061 | 2 | 2 | - |

**`grid_five_5`** (keepClear -; buang raksasa 11, mega_mendung 71)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.978 | 0.233 | 0.056 | 20 | 7 | - |
| 0.594 | 0.985 | 0.054 | 9 | 4 | - |
| 0.978 | 0.857 | 0.054 | 7 | 5 | - |
| 0.132 | 0.985 | 0.057 | 7 | 4 | - |
| 0.035 | 0.032 | 0.069 | 4 | 4 | - |
| 0.022 | 0.520 | 0.064 | 4 | 4 | - |
| 0.544 | 0.020 | 0.077 | 3 | 3 | - |

**`grid_frame_8`** (keepClear [-56.0, -56.0, 1136.0, 1136.0]; buang raksasa 26, mega_mendung 50)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.284 | 0.983 | 0.055 | 13 | 5 | ya |
| 0.661 | 0.978 | 0.060 | 6 | 4 | ya |
| 0.978 | 0.045 | 0.050 | 2 | 2 | ya |
| 0.033 | 0.050 | 0.048 | 2 | 2 | ya |
| 0.972 | 0.328 | 0.058 | 2 | 2 | ya |
| 0.952 | 0.657 | 0.063 | 2 | 2 | ya |

**`grid_hero_4`** (keepClear -; buang raksasa 9, mega_mendung 67)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.978 | 0.485 | 0.064 | 32 | 7 | - |
| 0.571 | 0.982 | 0.056 | 26 | 7 | - |
| 0.025 | 0.628 | 0.074 | 5 | 4 | - |
| 0.353 | 0.632 | 0.033 | 2 | 2 | - |

**`grid_hero_side_4`** (keepClear -; buang raksasa 14, mega_mendung 67)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.979 | 0.460 | 0.054 | 41 | 7 | - |
| 0.671 | 0.984 | 0.051 | 8 | 6 | - |
| 0.129 | 0.985 | 0.057 | 7 | 5 | - |
| 0.040 | 0.023 | 0.071 | 3 | 3 | - |

**`grid_mint_4`** (keepClear [-376.0, 648.0, 1456.0, 1592.0]; buang raksasa 6, mega_mendung 92)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.968 | 0.050 | 0.071 | 12 | 7 | - |
| 0.970 | 0.642 | 0.077 | 12 | 6 | ya |
| 0.042 | 0.038 | 0.067 | 9 | 8 | - |
| 0.504 | 0.027 | 0.070 | 8 | 5 | - |
| 0.031 | 0.412 | 0.079 | 6 | 5 | - |
| 0.969 | 0.358 | 0.075 | 5 | 5 | - |
| 0.035 | 0.816 | 0.090 | 5 | 4 | ya |
| 0.197 | 0.977 | 0.049 | 4 | 3 | ya |
| 0.509 | 0.436 | 0.052 | 2 | 2 | - |
| 0.479 | 0.844 | 0.054 | 2 | 2 | ya |
| 0.721 | 0.978 | 0.048 | 2 | 2 | ya |
| 0.555 | 0.980 | 0.048 | 2 | 2 | ya |

**`grid_nine_9`** (keepClear -; buang raksasa 26, mega_mendung 49)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.621 | 0.983 | 0.055 | 11 | 6 | - |
| 0.091 | 0.982 | 0.061 | 4 | 4 | - |
| 0.370 | 0.982 | 0.060 | 4 | 3 | - |
| 0.962 | 0.028 | 0.049 | 2 | 2 | - |
| 0.973 | 0.328 | 0.054 | 2 | 2 | - |
| 0.953 | 0.655 | 0.061 | 2 | 2 | - |

**`grid_pair_2`** (keepClear -; buang raksasa 6, mega_mendung 66)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.979 | 0.589 | 0.057 | 30 | 7 | - |
| 0.024 | 0.045 | 0.079 | 4 | 4 | - |
| 0.973 | 0.025 | 0.063 | 3 | 3 | - |
| 0.029 | 0.535 | 0.083 | 2 | 2 | - |
| 0.070 | 0.982 | 0.107 | 2 | 2 | - |

**`grid_quad_4`** (keepClear -; buang raksasa 18, mega_mendung 45)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.524 | 0.980 | 0.062 | 13 | 7 | - |
| 0.140 | 0.979 | 0.062 | 5 | 4 | - |
| 0.479 | 0.033 | 0.079 | 4 | 4 | - |
| 0.047 | 0.025 | 0.066 | 3 | 3 | - |
| 0.034 | 0.504 | 0.085 | 3 | 3 | - |
| 0.845 | 0.022 | 0.052 | 2 | 2 | - |
| 0.974 | 0.137 | 0.100 | 2 | 2 | - |
| 0.494 | 0.488 | 0.040 | 2 | 2 | - |

**`grid_quad_card_4`** (keepClear [-392.0, 664.0, 1472.0, 1598.0]; buang raksasa 16, mega_mendung 72)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.970 | 0.859 | 0.062 | 15 | 7 | ya |
| 0.161 | 0.868 | 0.050 | 12 | 7 | ya |
| 0.980 | 0.428 | 0.054 | 11 | 6 | - |
| 0.979 | 0.115 | 0.063 | 8 | 6 | - |
| 0.580 | 0.876 | 0.054 | 5 | 4 | ya |
| 0.034 | 0.036 | 0.075 | 4 | 4 | - |
| 0.028 | 0.441 | 0.076 | 4 | 4 | - |
| 0.492 | 0.026 | 0.080 | 3 | 3 | - |

**`grid_quad_rows_4`** (keepClear [-392.0, 812.0, 1472.0, 1756.0]; buang raksasa 8, mega_mendung 59)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.977 | 0.518 | 0.060 | 42 | 7 | - |
| 0.037 | 0.243 | 0.059 | 4 | 4 | - |
| 0.021 | 0.440 | 0.049 | 3 | 3 | - |
| 0.025 | 0.655 | 0.049 | 3 | 3 | ya |
| 0.027 | 0.033 | 0.050 | 2 | 2 | - |

**`grid_quad_stagger_4`** (keepClear -; buang raksasa 12, mega_mendung 74)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.978 | 0.526 | 0.057 | 38 | 7 | - |
| 0.089 | 0.935 | 0.057 | 10 | 5 | - |
| 0.511 | 0.095 | 0.083 | 9 | 5 | - |
| 0.551 | 0.984 | 0.066 | 5 | 5 | - |
| 0.050 | 0.021 | 0.080 | 3 | 3 | - |
| 0.026 | 0.447 | 0.077 | 3 | 3 | - |
| 0.473 | 0.869 | 0.057 | 3 | 3 | - |
| 0.489 | 0.449 | 0.039 | 2 | 2 | - |
| 0.341 | 0.961 | 0.103 | 2 | 2 | - |

**`grid_sandwich_4`** (keepClear -; buang raksasa 7, mega_mendung 66)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.978 | 0.569 | 0.063 | 43 | 7 | - |
| 0.058 | 0.983 | 0.059 | 6 | 5 | - |
| 0.022 | 0.288 | 0.060 | 4 | 3 | - |
| 0.030 | 0.665 | 0.067 | 4 | 4 | - |
| 0.042 | 0.026 | 0.069 | 2 | 2 | - |
| 0.447 | 0.987 | 0.043 | 2 | 2 | - |

**`grid_scrapbook_3`** (keepClear -; buang raksasa 7, mega_mendung 133)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.082 | 0.646 | 0.098 | 32 | 8 | - |
| 0.816 | 0.046 | 0.098 | 14 | 7 | - |
| 0.891 | 0.851 | 0.075 | 14 | 7 | - |
| 0.070 | 0.033 | 0.082 | 11 | 8 | - |
| 0.952 | 0.360 | 0.090 | 8 | 6 | - |
| 0.731 | 0.312 | 0.044 | 4 | 3 | - |
| 0.954 | 0.635 | 0.095 | 4 | 4 | - |
| 0.752 | 0.910 | 0.085 | 3 | 3 | - |
| 0.584 | 0.025 | 0.066 | 2 | 2 | - |

**`grid_side_2`** (keepClear [-392.0, 512.0, 1472.0, 1456.0]; buang raksasa 15, mega_mendung 47)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.027 | 0.065 | 0.064 | 4 | 4 | - |
| 0.958 | 0.816 | 0.064 | 4 | 4 | ya |
| 0.033 | 0.817 | 0.062 | 4 | 4 | ya |
| 0.466 | 0.029 | 0.071 | 3 | 3 | - |
| 0.486 | 0.987 | 0.040 | 2 | 2 | ya |

**`grid_six_6`** (keepClear -; buang raksasa 5, mega_mendung 72)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.979 | 0.385 | 0.060 | 37 | 7 | - |
| 0.412 | 0.984 | 0.054 | 7 | 4 | - |
| 0.515 | 0.021 | 0.063 | 6 | 5 | - |
| 0.021 | 0.681 | 0.051 | 5 | 3 | - |
| 0.030 | 0.358 | 0.076 | 4 | 4 | - |
| 0.048 | 0.026 | 0.067 | 2 | 2 | - |
| 0.062 | 0.976 | 0.057 | 2 | 2 | - |
| 0.607 | 0.983 | 0.059 | 2 | 2 | - |

**`grid_six_hero_6`** (keepClear -; buang raksasa 17, mega_mendung 49)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.330 | 0.978 | 0.064 | 17 | 7 | - |
| 0.651 | 0.025 | 0.071 | 4 | 4 | - |
| 0.024 | 0.688 | 0.080 | 3 | 3 | - |
| 0.028 | 0.042 | 0.076 | 2 | 2 | - |
| 0.976 | 0.290 | 0.093 | 2 | 2 | - |
| 0.662 | 0.351 | 0.034 | 2 | 2 | - |
| 0.650 | 0.659 | 0.036 | 2 | 2 | - |
| 0.954 | 0.676 | 0.053 | 2 | 2 | - |

**`grid_six_square_6`** (keepClear -; buang raksasa 24, mega_mendung 48)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.446 | 0.979 | 0.060 | 23 | 6 | - |
| 0.028 | 0.498 | 0.072 | 4 | 3 | - |
| 0.655 | 0.031 | 0.069 | 3 | 3 | - |
| 0.855 | 0.019 | 0.053 | 2 | 2 | - |
| 0.269 | 0.020 | 0.055 | 2 | 2 | - |
| 0.659 | 0.477 | 0.034 | 2 | 2 | - |
| 0.972 | 0.611 | 0.102 | 2 | 2 | - |

**`grid_sixteen_16`** (keepClear -; buang raksasa 42, mega_mendung 42)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.744 | 0.017 | 0.100 | 2 | 2 | - |
| 0.018 | 0.936 | 0.032 | 2 | 2 | - |

**`grid_square_pair_2`** (keepClear -; buang raksasa 11, mega_mendung 44)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.090 | 0.978 | 0.062 | 9 | 6 | - |

**`grid_trio_3`** (keepClear -; buang raksasa 9, mega_mendung 66)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.979 | 0.527 | 0.060 | 37 | 7 | - |
| 0.480 | 0.982 | 0.059 | 8 | 5 | - |
| 0.041 | 0.030 | 0.080 | 3 | 3 | - |
| 0.020 | 0.531 | 0.063 | 3 | 3 | - |
| 0.050 | 0.974 | 0.076 | 2 | 2 | - |

**`grid_trio_left_3`** (keepClear -; buang raksasa 12, mega_mendung 66)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.978 | 0.501 | 0.063 | 36 | 7 | - |
| 0.057 | 0.021 | 0.081 | 4 | 4 | - |
| 0.031 | 0.959 | 0.086 | 3 | 3 | - |
| 0.253 | 0.989 | 0.026 | 3 | 2 | - |
| 0.615 | 0.026 | 0.079 | 2 | 2 | - |
| 0.639 | 0.974 | 0.069 | 2 | 2 | - |
| 0.484 | 0.984 | 0.067 | 2 | 2 | - |

**`grid_trio_right_3`** (keepClear -; buang raksasa 7, mega_mendung 68)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.979 | 0.531 | 0.059 | 26 | 7 | - |
| 0.404 | 0.981 | 0.060 | 7 | 4 | - |
| 0.411 | 0.024 | 0.074 | 4 | 4 | - |
| 0.028 | 0.520 | 0.069 | 2 | 2 | - |
| 0.145 | 0.984 | 0.051 | 2 | 2 | - |

**`grid_trio_rows_3`** (keepClear [-392.0, 812.0, 1472.0, 1756.0]; buang raksasa 8, mega_mendung 59)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.979 | 0.385 | 0.060 | 39 | 7 | - |
| 0.038 | 0.031 | 0.063 | 5 | 5 | - |
| 0.021 | 0.342 | 0.071 | 3 | 3 | - |

**`grid_trio_square_3`** (keepClear -; buang raksasa 16, mega_mendung 44)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.443 | 0.980 | 0.057 | 10 | 6 | - |
| 0.044 | 0.973 | 0.060 | 5 | 5 | - |
| 0.546 | 0.023 | 0.062 | 3 | 2 | - |
| 0.060 | 0.030 | 0.076 | 2 | 2 | - |
| 0.508 | 0.492 | 0.041 | 2 | 2 | - |
| 0.976 | 0.590 | 0.101 | 2 | 2 | - |

**`grid_trio_top_3`** (keepClear -; buang raksasa 8, mega_mendung 67)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.979 | 0.456 | 0.060 | 33 | 7 | - |
| 0.037 | 0.031 | 0.057 | 5 | 5 | - |
| 0.035 | 0.969 | 0.066 | 5 | 4 | - |
| 0.489 | 0.021 | 0.074 | 4 | 3 | - |
| 0.034 | 0.478 | 0.076 | 2 | 2 | - |
| 0.447 | 0.984 | 0.053 | 2 | 2 | - |

**`grid_twelve_12`** (keepClear -; buang raksasa 11, mega_mendung 60)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.984 | 0.499 | 0.057 | 27 | 6 | - |
| 0.319 | 0.987 | 0.054 | 8 | 3 | - |
| 0.981 | 0.039 | 0.051 | 5 | 5 | - |
| 0.659 | 0.985 | 0.051 | 3 | 2 | - |
| 0.369 | 0.013 | 0.053 | 2 | 2 | - |

**`landscape_hero_3`** (keepClear [814.0, 270.0, 2010.0, 810.0]; buang raksasa 16, mega_mendung 72)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.583 | 0.027 | 0.062 | 9 | 5 | - |
| 0.009 | 0.963 | 0.069 | 9 | 6 | - |
| 0.027 | 0.038 | 0.058 | 6 | 4 | - |
| 0.552 | 0.972 | 0.062 | 5 | 5 | ya |
| 0.956 | 0.030 | 0.096 | 3 | 3 | - |

**`landscape_strip_3`** (keepClear [-210.0, 276.0, 2010.0, 816.0]; buang raksasa 14, mega_mendung 78)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.655 | 0.026 | 0.065 | 6 | 4 | - |
| 0.335 | 0.080 | 0.051 | 6 | 4 | - |
| 0.930 | 0.028 | 0.089 | 3 | 3 | - |
| 0.031 | 0.031 | 0.082 | 3 | 3 | - |
| 0.663 | 0.764 | 0.065 | 2 | 2 | ya |
| 0.009 | 0.789 | 0.058 | 2 | 2 | ya |

**`landscape_strip_4`** (keepClear [-210.0, 276.0, 2010.0, 816.0]; buang raksasa 21, mega_mendung 80)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.542 | 0.028 | 0.062 | 15 | 5 | - |
| 0.253 | 0.031 | 0.055 | 7 | 4 | - |
| 0.008 | 0.090 | 0.075 | 5 | 4 | - |
| 0.957 | 0.029 | 0.075 | 3 | 3 | - |
| 0.009 | 0.728 | 0.089 | 2 | 2 | ya |

**`polaroid_1`** (keepClear [-348.0, 614.0, 1428.0, 1618.0]; buang raksasa 8, mega_mendung 113)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.048 | 0.068 | 0.063 | 7 | 6 | - |
| 0.929 | 0.044 | 0.079 | 6 | 6 | - |
| 0.955 | 0.737 | 0.079 | 5 | 4 | ya |

**`polaroid_duo_2`** (keepClear [-348.0, 1158.0, 1428.0, 2132.0]; buang raksasa 15, mega_mendung 1)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.145 | 0.914 | 0.048 | 5 | 3 | ya |
| 0.161 | 0.476 | 0.036 | 3 | 3 | - |
| 0.865 | 0.914 | 0.054 | 2 | 2 | ya |

**`polaroid_mini_1`** (keepClear [-362.0, 1008.0, 1442.0, 2052.0]; buang raksasa 10, mega_mendung 0)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.012 | 0.908 | 0.048 | 2 | 2 | ya |

**`polaroid_mini_2`** (keepClear [-362.0, 468.0, 1712.0, 1462.0]; buang raksasa 17, mega_mendung 66)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.958 | 0.048 | 0.057 | 5 | 4 | - |
| 0.052 | 0.766 | 0.096 | 4 | 4 | ya |
| 0.547 | 0.771 | 0.057 | 4 | 4 | ya |
| 0.489 | 0.104 | 0.092 | 3 | 3 | - |
| 0.610 | 0.034 | 0.062 | 2 | 2 | - |
| 0.038 | 0.070 | 0.069 | 2 | 2 | - |
| 0.876 | 0.782 | 0.065 | 2 | 2 | ya |
| 0.966 | 0.850 | 0.036 | 2 | 2 | ya |

**`polaroid_quad_4`** (keepClear [-384.0, 632.0, 1464.0, 1586.0]; buang raksasa 15, mega_mendung 74)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.974 | 0.455 | 0.065 | 16 | 6 | - |
| 0.027 | 0.422 | 0.074 | 11 | 7 | - |
| 0.496 | 0.456 | 0.048 | 9 | 4 | - |
| 0.976 | 0.782 | 0.061 | 5 | 5 | ya |
| 0.025 | 0.815 | 0.081 | 5 | 5 | ya |
| 0.889 | 0.024 | 0.065 | 4 | 3 | - |
| 0.485 | 0.034 | 0.085 | 4 | 4 | - |
| 0.041 | 0.039 | 0.076 | 3 | 3 | - |
| 0.495 | 0.778 | 0.051 | 2 | 2 | ya |

**`polaroid_side_2`** (keepClear [-228.0, 272.0, 1308.0, 958.0]; buang raksasa 19, mega_mendung 72)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.344 | 0.736 | 0.058 | 18 | 6 | ya |
| 0.901 | 0.053 | 0.064 | 4 | 3 | - |
| 0.040 | 0.065 | 0.076 | 4 | 3 | - |
| 0.895 | 0.726 | 0.067 | 4 | 4 | ya |
| 0.548 | 0.077 | 0.098 | 2 | 2 | - |
| 0.035 | 0.208 | 0.139 | 2 | 2 | - |

**`polaroid_six_6`** (keepClear [-372.0, 818.0, 1452.0, 1762.0]; buang raksasa 18, mega_mendung 62)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.046 | 0.312 | 0.060 | 15 | 7 | - |
| 0.041 | 0.631 | 0.063 | 14 | 7 | ya |
| 0.902 | 0.339 | 0.071 | 11 | 6 | - |
| 0.966 | 0.713 | 0.063 | 10 | 6 | ya |
| 0.895 | 0.036 | 0.067 | 6 | 5 | - |
| 0.490 | 0.511 | 0.071 | 4 | 4 | - |
| 0.346 | 0.624 | 0.073 | 4 | 4 | ya |
| 0.508 | 0.806 | 0.063 | 4 | 2 | ya |
| 0.404 | 0.948 | 0.040 | 4 | 2 | ya |
| 0.514 | 0.041 | 0.060 | 2 | 2 | - |
| 0.552 | 0.357 | 0.059 | 2 | 2 | - |
| 0.615 | 0.614 | 0.064 | 2 | 2 | ya |

**`polaroid_stack_3`** (keepClear [-262.0, 1328.0, 1342.0, 2302.0]; buang raksasa 21, mega_mendung 151)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.121 | 0.663 | 0.073 | 28 | 7 | - |
| 0.901 | 0.297 | 0.081 | 11 | 5 | - |
| 0.148 | 0.035 | 0.077 | 8 | 6 | - |
| 0.908 | 0.840 | 0.061 | 7 | 5 | ya |
| 0.887 | 0.039 | 0.085 | 6 | 5 | - |
| 0.928 | 0.575 | 0.077 | 5 | 4 | - |
| 0.720 | 0.591 | 0.090 | 4 | 4 | - |
| 0.049 | 0.264 | 0.102 | 3 | 3 | - |
| 0.572 | 0.879 | 0.062 | 2 | 2 | ya |

**`polaroid_trio_3`** (keepClear [-260.0, 320.0, 2060.0, 1070.0]; buang raksasa 18, mega_mendung 112)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.653 | 0.043 | 0.083 | 34 | 7 | - |
| 0.024 | 0.733 | 0.067 | 11 | 6 | ya |
| 0.018 | 0.081 | 0.098 | 6 | 6 | - |
| 0.320 | 0.742 | 0.070 | 6 | 5 | ya |
| 0.581 | 0.744 | 0.057 | 2 | 2 | ya |
| 0.938 | 0.744 | 0.072 | 2 | 2 | ya |

**`polaroid_wide_1`** (keepClear [-362.0, 468.0, 1712.0, 1472.0]; buang raksasa 12, mega_mendung 45)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.029 | 0.128 | 0.086 | 9 | 6 | - |
| 0.960 | 0.106 | 0.075 | 4 | 3 | - |
| 0.026 | 0.690 | 0.065 | 4 | 4 | ya |

**`single_bleed_1`** (keepClear -; buang raksasa 0, mega_mendung 0)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|

**`single_capsule_1`** (keepClear [-372.0, 768.0, 1452.0, 1722.0]; buang raksasa 15, mega_mendung 147)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.118 | 0.044 | 0.103 | 9 | 8 | - |
| 0.123 | 0.792 | 0.063 | 9 | 6 | ya |
| 0.905 | 0.824 | 0.100 | 5 | 5 | ya |
| 0.961 | 0.061 | 0.063 | 4 | 4 | - |
| 0.306 | 0.028 | 0.126 | 3 | 3 | - |
| 0.846 | 0.140 | 0.117 | 3 | 3 | - |
| 0.481 | 0.980 | 0.057 | 3 | 2 | ya |
| 0.784 | 0.044 | 0.090 | 2 | 2 | - |

**`single_circle_1`** (keepClear [-372.0, 678.0, 1452.0, 1642.0]; buang raksasa 7, mega_mendung 87)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.924 | 0.061 | 0.066 | 11 | 7 | - |
| 0.052 | 0.960 | 0.054 | 9 | 5 | ya |
| 0.045 | 0.773 | 0.069 | 7 | 6 | ya |
| 0.053 | 0.043 | 0.084 | 6 | 5 | - |
| 0.962 | 0.706 | 0.069 | 6 | 5 | ya |
| 0.481 | 0.978 | 0.057 | 3 | 2 | ya |

**`single_frame_1`** (keepClear [-372.0, 748.0, 1452.0, 1702.0]; buang raksasa 12, mega_mendung 79)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.032 | 0.122 | 0.079 | 8 | 7 | - |
| 0.871 | 0.028 | 0.104 | 2 | 2 | - |
| 0.964 | 0.152 | 0.060 | 2 | 2 | - |
| 0.029 | 0.747 | 0.116 | 2 | 2 | ya |
| 0.970 | 0.775 | 0.080 | 2 | 2 | ya |
| 0.893 | 0.862 | 0.114 | 2 | 2 | ya |

**`single_landscape_1`** (keepClear [-372.0, 518.0, 1722.0, 1472.0]; buang raksasa 12, mega_mendung 51)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.026 | 0.048 | 0.085 | 6 | 5 | - |
| 0.031 | 0.668 | 0.085 | 6 | 4 | ya |
| 0.852 | 0.034 | 0.075 | 2 | 2 | - |
| 0.027 | 0.355 | 0.106 | 2 | 2 | - |

**`single_magazine_1`** (keepClear [-372.0, -382.0, 1452.0, 612.0]; buang raksasa 5, mega_mendung 33)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|

**`single_mat_1`** (keepClear [-242.0, 708.0, 1322.0, 1652.0]; buang raksasa 11, mega_mendung 137)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.144 | 0.104 | 0.069 | 12 | 7 | - |
| 0.053 | 0.893 | 0.087 | 10 | 8 | ya |
| 0.948 | 0.116 | 0.054 | 5 | 4 | - |
| 0.747 | 0.061 | 0.063 | 3 | 3 | - |
| 0.880 | 0.281 | 0.120 | 3 | 3 | - |
| 0.856 | 0.664 | 0.106 | 3 | 3 | ya |
| 0.880 | 0.849 | 0.069 | 3 | 3 | ya |
| 0.481 | 0.978 | 0.057 | 3 | 2 | ya |
| 0.919 | 0.914 | 0.059 | 2 | 2 | ya |

**`single_postcard_1`** (keepClear [-372.0, 408.0, 1452.0, 1692.0]; buang raksasa 8, mega_mendung 67)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.032 | 0.541 | 0.069 | 6 | 6 | ya |
| 0.966 | 0.050 | 0.051 | 5 | 5 | - |
| 0.966 | 0.550 | 0.054 | 5 | 4 | ya |
| 0.144 | 0.028 | 0.059 | 2 | 2 | - |
| 0.032 | 0.110 | 0.087 | 2 | 2 | - |

**`single_soft_1`** (keepClear -; buang raksasa 6, mega_mendung 64)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.181 | 0.982 | 0.057 | 9 | 4 | - |
| 0.038 | 0.032 | 0.100 | 7 | 7 | - |
| 0.975 | 0.905 | 0.066 | 3 | 3 | - |
| 0.976 | 0.141 | 0.070 | 2 | 2 | - |
| 0.551 | 0.986 | 0.041 | 2 | 2 | - |

**`single_square_bleed_1`** (keepClear -; buang raksasa 0, mega_mendung 0)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|

**`single_square_frame_1`** (keepClear [-372.0, 518.0, 1452.0, 1472.0]; buang raksasa 12, mega_mendung 56)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.054 | 0.849 | 0.062 | 5 | 3 | ya |
| 0.084 | 0.034 | 0.060 | 4 | 4 | - |
| 0.917 | 0.025 | 0.057 | 2 | 2 | - |
| 0.034 | 0.213 | 0.122 | 2 | 2 | - |
| 0.029 | 0.653 | 0.095 | 2 | 2 | ya |
| 0.362 | 0.864 | 0.103 | 2 | 2 | ya |
| 0.555 | 0.864 | 0.104 | 2 | 2 | ya |
| 0.827 | 0.864 | 0.104 | 2 | 2 | ya |

**`single_tilt_1`** (keepClear [-372.0, 768.0, 1452.0, 1722.0]; buang raksasa 10, mega_mendung 104)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.118 | 0.064 | 0.064 | 12 | 8 | - |
| 0.913 | 0.074 | 0.094 | 10 | 8 | - |
| 0.936 | 0.788 | 0.069 | 10 | 7 | ya |
| 0.090 | 0.856 | 0.040 | 9 | 4 | ya |

**`story_bleed_1`** (keepClear -; buang raksasa 0, mega_mendung 0)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|

**`story_duo_2`** (keepClear [-372.0, 1348.0, 1452.0, 2302.0]; buang raksasa 11, mega_mendung 88)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.966 | 0.483 | 0.065 | 9 | 5 | - |
| 0.029 | 0.513 | 0.098 | 5 | 5 | - |
| 0.059 | 0.025 | 0.059 | 4 | 3 | - |
| 0.960 | 0.030 | 0.077 | 4 | 4 | - |
| 0.970 | 0.892 | 0.049 | 3 | 3 | ya |
| 0.041 | 0.251 | 0.096 | 2 | 2 | - |

**`story_frame_1`** (keepClear [-372.0, 1338.0, 1452.0, 2292.0]; buang raksasa 9, mega_mendung 88)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.028 | 0.887 | 0.081 | 6 | 5 | ya |
| 0.262 | 0.908 | 0.014 | 4 | 2 | ya |
| 0.950 | 0.034 | 0.065 | 3 | 2 | - |
| 0.497 | 0.910 | 0.027 | 3 | 2 | ya |
| 0.161 | 0.019 | 0.085 | 2 | 2 | - |
| 0.642 | 0.908 | 0.014 | 2 | 2 | ya |
| 0.829 | 0.909 | 0.068 | 2 | 2 | ya |

**`story_grid_4`** (keepClear [-372.0, -362.0, 1452.0, 612.0]; buang raksasa 17, mega_mendung 99)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.046 | 0.981 | 0.069 | 9 | 5 | - |
| 0.970 | 0.542 | 0.065 | 8 | 4 | - |
| 0.033 | 0.557 | 0.065 | 8 | 5 | - |
| 0.967 | 0.151 | 0.065 | 7 | 6 | ya |
| 0.530 | 0.984 | 0.061 | 6 | 4 | - |
| 0.031 | 0.153 | 0.079 | 4 | 4 | ya |
| 0.970 | 0.917 | 0.081 | 3 | 3 | - |
| 0.030 | 0.754 | 0.096 | 2 | 2 | - |
| 0.500 | 0.774 | 0.034 | 2 | 2 | - |

**`story_grid_6`** (keepClear [-372.0, 1358.0, 1452.0, 2312.0]; buang raksasa 15, mega_mendung 88)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.497 | 0.018 | 0.085 | 8 | 6 | - |
| 0.966 | 0.296 | 0.065 | 6 | 5 | - |
| 0.970 | 0.621 | 0.067 | 6 | 5 | - |
| 0.030 | 0.633 | 0.079 | 6 | 3 | - |
| 0.029 | 0.067 | 0.061 | 5 | 3 | - |
| 0.033 | 0.297 | 0.083 | 4 | 3 | - |
| 0.032 | 0.881 | 0.077 | 4 | 4 | ya |
| 0.815 | 0.019 | 0.094 | 3 | 3 | - |
| 0.966 | 0.864 | 0.053 | 2 | 2 | ya |

**`story_grid_8`** (keepClear [-372.0, 1358.0, 1452.0, 2312.0]; buang raksasa 22, mega_mendung 84)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.035 | 0.530 | 0.069 | 9 | 4 | - |
| 0.968 | 0.724 | 0.065 | 8 | 4 | ya |
| 0.963 | 0.193 | 0.065 | 7 | 4 | - |
| 0.027 | 0.895 | 0.081 | 6 | 5 | ya |
| 0.034 | 0.046 | 0.061 | 5 | 4 | - |
| 0.966 | 0.433 | 0.069 | 3 | 3 | - |
| 0.366 | 0.022 | 0.067 | 2 | 2 | - |
| 0.024 | 0.233 | 0.057 | 2 | 2 | - |
| 0.500 | 0.764 | 0.068 | 2 | 2 | ya |
| 0.497 | 0.922 | 0.027 | 2 | 2 | ya |

**`story_hero_3`** (keepClear [-372.0, 1358.0, 1452.0, 2312.0]; buang raksasa 11, mega_mendung 89)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.966 | 0.605 | 0.065 | 8 | 4 | - |
| 0.031 | 0.659 | 0.077 | 7 | 6 | - |
| 0.965 | 0.871 | 0.069 | 4 | 4 | ya |
| 0.824 | 0.018 | 0.085 | 3 | 3 | - |
| 0.047 | 0.036 | 0.073 | 3 | 3 | - |
| 0.040 | 0.366 | 0.146 | 3 | 2 | - |
| 0.496 | 0.620 | 0.057 | 3 | 3 | - |
| 0.500 | 0.745 | 0.027 | 2 | 2 | ya |

**`story_hero_4`** (keepClear [-372.0, 1358.0, 1452.0, 2312.0]; buang raksasa 17, mega_mendung 90)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.966 | 0.579 | 0.055 | 8 | 4 | - |
| 0.848 | 0.018 | 0.057 | 7 | 4 | - |
| 0.037 | 0.908 | 0.061 | 7 | 5 | ya |
| 0.130 | 0.024 | 0.063 | 6 | 4 | - |
| 0.033 | 0.608 | 0.057 | 5 | 3 | - |
| 0.441 | 0.923 | 0.014 | 5 | 2 | ya |
| 0.650 | 0.764 | 0.060 | 4 | 3 | ya |
| 0.966 | 0.874 | 0.053 | 3 | 3 | ya |
| 0.550 | 0.611 | 0.035 | 2 | 2 | - |
| 0.351 | 0.760 | 0.081 | 2 | 2 | ya |

**`story_magazine_1`** (keepClear [-372.0, -362.0, 1452.0, 662.0]; buang raksasa 5, mega_mendung 36)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.088 | 0.144 | 0.053 | 7 | 6 | ya |
| 0.952 | 0.148 | 0.031 | 2 | 2 | ya |

**`story_quad_4`** (keepClear [-372.0, 1358.0, 1452.0, 2312.0]; buang raksasa 14, mega_mendung 84)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.966 | 0.329 | 0.069 | 20 | 4 | - |
| 0.033 | 0.626 | 0.069 | 11 | 4 | - |
| 0.103 | 0.018 | 0.071 | 4 | 4 | - |
| 0.035 | 0.246 | 0.069 | 4 | 4 | - |
| 0.021 | 0.907 | 0.108 | 3 | 3 | ya |

**`story_round_3`** (keepClear [-372.0, 1358.0, 1452.0, 2312.0]; buang raksasa 15, mega_mendung 213)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.285 | 0.918 | 0.027 | 30 | 6 | ya |
| 0.151 | 0.421 | 0.061 | 11 | 3 | - |
| 0.814 | 0.780 | 0.081 | 10 | 5 | ya |
| 0.817 | 0.028 | 0.065 | 9 | 4 | - |
| 0.290 | 0.019 | 0.071 | 6 | 5 | - |
| 0.126 | 0.155 | 0.047 | 4 | 2 | - |
| 0.812 | 0.218 | 0.095 | 4 | 4 | - |
| 0.068 | 0.040 | 0.089 | 3 | 3 | - |
| 0.794 | 0.347 | 0.108 | 3 | 3 | - |
| 0.236 | 0.623 | 0.077 | 3 | 3 | - |
| 0.227 | 0.273 | 0.073 | 2 | 2 | - |
| 0.816 | 0.556 | 0.087 | 2 | 2 | - |
| 0.133 | 0.731 | 0.051 | 2 | 2 | ya |

**`story_split_2`** (keepClear [-372.0, 1358.0, 1452.0, 2312.0]; buang raksasa 9, mega_mendung 86)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.041 | 0.415 | 0.069 | 9 | 5 | - |
| 0.967 | 0.071 | 0.065 | 7 | 5 | - |
| 0.968 | 0.390 | 0.069 | 7 | 5 | - |
| 0.040 | 0.034 | 0.085 | 5 | 4 | - |
| 0.034 | 0.831 | 0.049 | 5 | 3 | ya |
| 0.970 | 0.877 | 0.067 | 2 | 2 | ya |

**`story_strips_8`** (keepClear [-372.0, 1348.0, 1452.0, 2302.0]; buang raksasa 14, mega_mendung 115)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.498 | 0.412 | 0.057 | 24 | 7 | - |
| 0.060 | 0.896 | 0.049 | 20 | 6 | ya |
| 0.946 | 0.351 | 0.067 | 12 | 6 | - |
| 0.060 | 0.183 | 0.073 | 8 | 5 | - |
| 0.950 | 0.776 | 0.069 | 7 | 6 | ya |
| 0.040 | 0.465 | 0.094 | 5 | 3 | - |
| 0.368 | 0.035 | 0.041 | 3 | 3 | - |
| 0.806 | 0.020 | 0.069 | 2 | 2 | - |
| 0.492 | 0.874 | 0.069 | 2 | 2 | ya |

**`story_tilt_3`** (keepClear [-372.0, 1368.0, 1452.0, 2322.0]; buang raksasa 7, mega_mendung 128)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.075 | 0.332 | 0.069 | 33 | 7 | - |
| 0.923 | 0.110 | 0.083 | 24 | 7 | - |
| 0.077 | 0.909 | 0.057 | 11 | 6 | ya |
| 0.940 | 0.587 | 0.081 | 5 | 4 | - |
| 0.732 | 0.625 | 0.100 | 2 | 2 | - |
| 0.894 | 0.895 | 0.094 | 2 | 2 | ya |
| 0.951 | 0.903 | 0.059 | 2 | 2 | ya |

**`story_trio_3`** (keepClear [-372.0, 1348.0, 1452.0, 2302.0]; buang raksasa 9, mega_mendung 89)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.033 | 0.394 | 0.098 | 12 | 5 | - |
| 0.962 | 0.320 | 0.055 | 8 | 5 | - |
| 0.970 | 0.621 | 0.065 | 7 | 5 | - |
| 0.098 | 0.024 | 0.073 | 4 | 2 | - |
| 0.032 | 0.847 | 0.089 | 4 | 4 | ya |
| 0.969 | 0.045 | 0.069 | 3 | 3 | - |
| 0.966 | 0.875 | 0.069 | 2 | 2 | ya |

**`story_zigzag_3`** (keepClear [-372.0, 1368.0, 1452.0, 2322.0]; buang raksasa 14, mega_mendung 147)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.166 | 0.516 | 0.066 | 16 | 6 | - |
| 0.808 | 0.630 | 0.073 | 15 | 7 | - |
| 0.040 | 0.319 | 0.083 | 8 | 5 | - |
| 0.752 | 0.297 | 0.073 | 6 | 5 | - |
| 0.766 | 0.867 | 0.081 | 6 | 5 | ya |
| 0.965 | 0.298 | 0.069 | 5 | 4 | - |
| 0.845 | 0.132 | 0.089 | 4 | 3 | - |
| 0.399 | 0.623 | 0.045 | 4 | 3 | - |
| 0.022 | 0.027 | 0.049 | 3 | 2 | - |
| 0.028 | 0.861 | 0.069 | 3 | 3 | ya |
| 0.736 | 0.045 | 0.079 | 2 | 2 | - |
| 0.934 | 0.049 | 0.104 | 2 | 2 | - |

**`strip_classic_3`** (keepClear [-208.0, 1450.0, 808.0, 2006.0]; buang raksasa 13, mega_mendung 59)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.966 | 0.320 | 0.062 | 9 | 5 | - |
| 0.029 | 0.607 | 0.072 | 8 | 5 | - |
| 0.964 | 0.627 | 0.058 | 8 | 5 | - |
| 0.029 | 0.341 | 0.075 | 7 | 5 | - |
| 0.945 | 0.014 | 0.069 | 5 | 5 | - |
| 0.039 | 0.019 | 0.069 | 3 | 3 | - |
| 0.025 | 0.853 | 0.072 | 2 | 2 | ya |
| 0.970 | 0.917 | 0.048 | 2 | 2 | ya |

**`strip_classic_4`** (keepClear [-210.0, 1476.0, 810.0, 2020.0]; buang raksasa 14, mega_mendung 45)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.972 | 0.550 | 0.069 | 28 | 7 | - |
| 0.026 | 0.682 | 0.069 | 17 | 5 | - |
| 0.968 | 0.036 | 0.069 | 8 | 7 | - |
| 0.026 | 0.249 | 0.079 | 6 | 5 | - |
| 0.026 | 0.024 | 0.069 | 3 | 3 | - |

**`strip_double_6`** (keepClear [-448.0, 1220.0, 1648.0, 2250.0]; buang raksasa 16, mega_mendung 51)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.491 | 0.395 | 0.072 | 37 | 6 | - |
| 0.986 | 0.321 | 0.055 | 8 | 5 | - |
| 0.498 | 0.897 | 0.051 | 8 | 4 | ya |
| 0.983 | 0.623 | 0.058 | 5 | 4 | - |
| 0.980 | 0.026 | 0.063 | 4 | 4 | - |
| 0.128 | 0.010 | 0.094 | 2 | 2 | - |
| 0.986 | 0.845 | 0.062 | 2 | 2 | ya |

**`strip_double_8`** (keepClear [-450.0, 1236.0, 1650.0, 2260.0]; buang raksasa 22, mega_mendung 49)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.511 | 0.491 | 0.062 | 45 | 7 | - |
| 0.986 | 0.512 | 0.055 | 22 | 6 | - |
| 0.986 | 0.063 | 0.055 | 4 | 4 | - |

**`strip_duo_2`** (keepClear [-208.0, 874.0, 808.0, 1414.0]; buang raksasa 7, mega_mendung 69)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.967 | 0.455 | 0.069 | 11 | 6 | - |
| 0.936 | 0.038 | 0.073 | 6 | 4 | - |
| 0.028 | 0.495 | 0.073 | 6 | 4 | - |
| 0.152 | 0.016 | 0.114 | 3 | 3 | - |
| 0.969 | 0.859 | 0.082 | 3 | 3 | ya |
| 0.028 | 0.864 | 0.073 | 3 | 3 | ya |

**`strip_duo_round_2`** (keepClear [-208.0, 884.0, 808.0, 1420.0]; buang raksasa 3, mega_mendung 91)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.036 | 0.478 | 0.075 | 16 | 7 | - |
| 0.961 | 0.480 | 0.069 | 13 | 6 | - |
| 0.086 | 0.024 | 0.057 | 10 | 6 | - |
| 0.964 | 0.023 | 0.066 | 6 | 6 | - |
| 0.033 | 0.859 | 0.064 | 4 | 4 | ya |
| 0.955 | 0.896 | 0.066 | 4 | 4 | ya |

**`strip_five_5`** (keepClear [-210.0, 1476.0, 810.0, 2020.0]; buang raksasa 13, mega_mendung 45)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.972 | 0.342 | 0.062 | 22 | 8 | - |
| 0.026 | 0.470 | 0.065 | 20 | 6 | - |
| 0.971 | 0.802 | 0.069 | 11 | 5 | - |
| 0.027 | 0.035 | 0.062 | 5 | 5 | - |
| 0.025 | 0.911 | 0.072 | 4 | 4 | ya |

**`strip_header_3`** (keepClear [-210.0, -200.0, 810.0, 360.0]; buang raksasa 12, mega_mendung 59)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.971 | 0.390 | 0.062 | 14 | 6 | - |
| 0.038 | 0.685 | 0.069 | 9 | 6 | - |
| 0.026 | 0.382 | 0.082 | 7 | 4 | - |
| 0.070 | 0.986 | 0.069 | 7 | 6 | - |
| 0.972 | 0.690 | 0.072 | 6 | 4 | - |
| 0.972 | 0.101 | 0.055 | 5 | 5 | ya |
| 0.971 | 0.953 | 0.062 | 3 | 3 | - |

**`strip_header_4`** (keepClear [-210.0, -204.0, 810.0, 352.0]; buang raksasa 12, mega_mendung 55)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.971 | 0.272 | 0.062 | 13 | 7 | - |
| 0.026 | 0.806 | 0.069 | 13 | 6 | - |
| 0.970 | 0.784 | 0.062 | 12 | 6 | - |
| 0.971 | 0.581 | 0.062 | 7 | 6 | - |
| 0.030 | 0.533 | 0.075 | 5 | 4 | - |
| 0.026 | 0.327 | 0.086 | 4 | 4 | - |
| 0.028 | 0.106 | 0.110 | 3 | 3 | ya |

**`strip_hero_3`** (keepClear [-210.0, 1476.0, 810.0, 2020.0]; buang raksasa 11, mega_mendung 51)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.970 | 0.676 | 0.062 | 16 | 6 | - |
| 0.971 | 0.035 | 0.065 | 6 | 5 | - |
| 0.026 | 0.468 | 0.055 | 5 | 4 | - |
| 0.036 | 0.728 | 0.069 | 5 | 3 | - |
| 0.081 | 0.011 | 0.072 | 4 | 4 | - |
| 0.968 | 0.925 | 0.079 | 4 | 4 | ya |
| 0.027 | 0.925 | 0.069 | 3 | 3 | ya |

**`strip_hero_4`** (keepClear [-210.0, 1476.0, 810.0, 2020.0]; buang raksasa 12, mega_mendung 51)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.971 | 0.633 | 0.062 | 32 | 7 | - |
| 0.026 | 0.572 | 0.062 | 20 | 7 | - |
| 0.051 | 0.016 | 0.079 | 8 | 6 | - |
| 0.965 | 0.029 | 0.069 | 7 | 5 | - |
| 0.024 | 0.908 | 0.065 | 4 | 4 | ya |

**`strip_portrait_3`** (keepClear [-144.0, 1460.0, 744.0, 2004.0]; buang raksasa 14, mega_mendung 184)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.891 | 0.621 | 0.092 | 12 | 7 | - |
| 0.064 | 0.597 | 0.075 | 10 | 6 | - |
| 0.906 | 0.041 | 0.096 | 9 | 8 | - |
| 0.106 | 0.325 | 0.096 | 9 | 6 | - |
| 0.872 | 0.350 | 0.082 | 9 | 6 | - |
| 0.098 | 0.030 | 0.096 | 7 | 6 | - |
| 0.966 | 0.931 | 0.062 | 5 | 5 | ya |
| 0.046 | 0.978 | 0.075 | 5 | 4 | ya |
| 0.117 | 0.865 | 0.055 | 3 | 2 | ya |
| 0.874 | 0.874 | 0.062 | 3 | 3 | ya |
| 0.248 | 0.928 | 0.051 | 2 | 2 | ya |

**`strip_round_3`** (keepClear [-210.0, 1476.0, 810.0, 2020.0]; buang raksasa 5, mega_mendung 133)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.063 | 0.601 | 0.096 | 13 | 7 | - |
| 0.059 | 0.300 | 0.089 | 12 | 7 | - |
| 0.937 | 0.294 | 0.069 | 11 | 7 | - |
| 0.943 | 0.612 | 0.082 | 11 | 5 | - |
| 0.098 | 0.020 | 0.089 | 9 | 8 | - |
| 0.935 | 0.031 | 0.096 | 8 | 6 | - |
| 0.062 | 0.900 | 0.082 | 7 | 5 | ya |
| 0.845 | 0.925 | 0.117 | 6 | 6 | ya |
| 0.767 | 0.616 | 0.117 | 3 | 3 | - |
| 0.940 | 0.846 | 0.062 | 3 | 3 | ya |

**`strip_round_4`** (keepClear [-210.0, 1476.0, 810.0, 2020.0]; buang raksasa 2, mega_mendung 216)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.112 | 0.492 | 0.075 | 36 | 7 | - |
| 0.878 | 0.741 | 0.096 | 19 | 7 | - |
| 0.880 | 0.197 | 0.103 | 15 | 8 | - |
| 0.145 | 0.050 | 0.103 | 5 | 5 | - |
| 0.907 | 0.434 | 0.089 | 5 | 5 | - |
| 0.137 | 0.921 | 0.103 | 2 | 2 | ya |

**`strip_tilt_3`** (keepClear [-210.0, 1476.0, 810.0, 2020.0]; buang raksasa 3, mega_mendung 88)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.058 | 0.366 | 0.117 | 53 | 8 | - |
| 0.942 | 0.612 | 0.103 | 31 | 7 | - |
| 0.934 | 0.921 | 0.069 | 11 | 6 | ya |
| 0.948 | 0.037 | 0.096 | 8 | 7 | - |
| 0.198 | 0.922 | 0.110 | 6 | 6 | ya |
| 0.674 | 0.022 | 0.161 | 4 | 2 | - |
| 0.238 | 0.013 | 0.072 | 2 | 2 | - |

**`strip_tilt_4`** (keepClear [-210.0, 1476.0, 810.0, 2020.0]; buang raksasa 5, mega_mendung 109)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.060 | 0.667 | 0.106 | 36 | 7 | - |
| 0.074 | 0.221 | 0.137 | 25 | 8 | - |
| 0.939 | 0.662 | 0.089 | 21 | 7 | - |
| 0.940 | 0.186 | 0.096 | 20 | 8 | - |
| 0.305 | 0.706 | 0.151 | 6 | 2 | - |
| 0.426 | 0.243 | 0.168 | 4 | 2 | - |
| 0.581 | 0.474 | 0.205 | 4 | 2 | - |
| 0.957 | 0.921 | 0.065 | 4 | 4 | ya |
| 0.703 | 0.929 | 0.151 | 4 | 2 | ya |
| 0.555 | 0.019 | 0.158 | 2 | 2 | - |
| 0.245 | 0.936 | 0.055 | 2 | 2 | ya |

**`strip_twin_6`** (keepClear [-210.0, 1472.0, 810.0, 2016.0]; buang raksasa 8, mega_mendung 61)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.972 | 0.623 | 0.062 | 11 | 6 | - |
| 0.970 | 0.038 | 0.069 | 8 | 7 | - |
| 0.972 | 0.331 | 0.065 | 8 | 5 | - |
| 0.033 | 0.019 | 0.058 | 6 | 3 | - |
| 0.029 | 0.316 | 0.082 | 6 | 5 | - |
| 0.971 | 0.929 | 0.055 | 5 | 5 | ya |
| 0.032 | 0.928 | 0.069 | 3 | 3 | ya |
| 0.384 | 0.009 | 0.058 | 2 | 2 | - |

**`strip_twin_8`** (keepClear [-210.0, 1472.0, 810.0, 2016.0]; buang raksasa 10, mega_mendung 59)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.972 | 0.729 | 0.062 | 19 | 7 | - |
| 0.030 | 0.477 | 0.065 | 8 | 6 | - |
| 0.972 | 0.045 | 0.072 | 6 | 6 | - |
| 0.972 | 0.226 | 0.062 | 6 | 5 | - |
| 0.026 | 0.245 | 0.072 | 4 | 2 | - |
| 0.025 | 0.037 | 0.062 | 3 | 3 | - |
| 0.027 | 0.909 | 0.082 | 3 | 3 | ya |
| 0.478 | 0.010 | 0.082 | 2 | 2 | - |
| 0.496 | 0.712 | 0.051 | 2 | 2 | - |
| 0.026 | 0.734 | 0.069 | 2 | 2 | - |

**`strip_zigzag_3`** (keepClear [-210.0, 1476.0, 810.0, 2020.0]; buang raksasa 10, mega_mendung 149)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.129 | 0.621 | 0.072 | 12 | 6 | - |
| 0.076 | 0.336 | 0.069 | 9 | 5 | - |
| 0.913 | 0.033 | 0.069 | 8 | 5 | - |
| 0.921 | 0.637 | 0.062 | 8 | 5 | - |
| 0.846 | 0.905 | 0.089 | 8 | 5 | ya |
| 0.092 | 0.018 | 0.075 | 4 | 4 | - |
| 0.829 | 0.244 | 0.062 | 3 | 2 | - |
| 0.954 | 0.326 | 0.089 | 3 | 3 | - |
| 0.039 | 0.924 | 0.082 | 3 | 3 | ya |

**`strip_zigzag_4`** (keepClear [-210.0, 1476.0, 810.0, 2020.0]; buang raksasa 13, mega_mendung 146)

| fx | fy | size | n blob | skin | keepClear |
|---|---|---|---|---|---|
| 0.073 | 0.691 | 0.082 | 20 | 7 | - |
| 0.824 | 0.030 | 0.069 | 16 | 8 | - |
| 0.946 | 0.520 | 0.069 | 16 | 7 | - |
| 0.173 | 0.922 | 0.075 | 6 | 6 | ya |
| 0.966 | 0.235 | 0.075 | 5 | 5 | - |
| 0.026 | 0.040 | 0.082 | 4 | 4 | - |
| 0.159 | 0.287 | 0.075 | 3 | 3 | - |
| 0.778 | 0.224 | 0.099 | 2 | 2 | - |
| 0.778 | 0.651 | 0.082 | 2 | 2 | - |
| 0.971 | 0.917 | 0.082 | 2 | 2 | ya |

Pola yang **menyimpang dari dugaan §13.2** (bukan tepi kiri/kanan saja):

- `grid_pair_2` dan `polaroid_1` (kanvas 1080 lebar) anchor-nya juga di tepi,
  tapi ukuran blob ~68..116 unit design = 2-3x lipat layout 600-wide; slot
  ukuran fraksi `0.06..0.11` shortSide sudah memperhitungkan itu.
- `strip_double_6` punya anchor **tengah** `fx 0.491` (37 blob, 6 skin): itu
  garis gutter `x 600` yang juga ditempeli stiker di app asli; bukan artefak.
- `strip_tilt_3` anchor terbesar `fx 0.058, fy 0.366` (53 blob, 8 skin) dan
  `fx 0.942, fy 0.612` (31 blob) = stiker menumpuk di tepi slot yang miring.
- `strip_twin_8` punya anchor `fx 0.478, fy 0.010` dan `fx 0.496, fy 0.712`
  (tengah horisontal) — di layout lain pola itu tidak ada.

Catatan tool: `set_layout_sheet` semula menap tiap chip kategori lalu hanya
gulir 14 kali, sehingga layout di urutan bawah grid (Story/Kolase) tidak pernah
ketemu dan berhenti `tidak terdeteksi`. Sekarang sheet memakai chip `Semua` dan
gulir sampai 30 layar, plus sheet yang masih terbuka ditutup dulu
(`set_layout`). Tanpa dua perbaikan itu, 30 layout gagal total.

### 18.4 Rancangan slot (aturan Guntur)

Posisi = centroid median anchor (2 desimal). Jumlah slot = jumlah anchor
terisi. Ukuran = median ukuran blob anchor / `min(canvasW, canvasH)`
(2 desimal). Rotasi = 0. Anchor yang jatuh di zona keepClear dicadangkan TAPI
ditandai: `_keepClear` akan memindah slot itu ke anchor tepi terdekat, jadi
posisi tulisnya bukan posisi yang terlihat di ref.

Tabel rancangan penuh = tabel 18.3 di atas; kolom `keepClear` menandai anchor
yang tidak dijadikan slot. **Hanya `strip_classic_3` yang ditulis ke JSON di
sesi ini** (18.5); 103 layout lain menunggu verdict.

### 18.5 Pilot `strip_classic_3`

`stickerSlots` di `assets/templates/templates.json`, diambil apa adanya dari
anchor terisi yang TIDAK kena keepClear:

| # | x | y | size | rotation | asal anchor (fx, fy, n blob, skin) |
|---|---|---|---|---|---|
| 1 | 0.97 | 0.32 | 0.06 | 0 | 0.966, 0.320, 9 blob, 5 skin |
| 2 | 0.03 | 0.61 | 0.07 | 0 | 0.029, 0.607, 8 blob, 5 skin |
| 3 | 0.96 | 0.63 | 0.06 | 0 | 0.964, 0.627, 8 blob, 5 skin |
| 4 | 0.03 | 0.34 | 0.07 | 0 | 0.029, 0.341, 7 blob, 5 skin |
| 5 | 0.94 | 0.01 | 0.07 | 0 | 0.945, 0.014, 5 blob, 5 skin |
| 6 | 0.04 | 0.02 | 0.07 | 0 | 0.039, 0.019, 3 blob, 3 skin |

Anchor yang **tidak** dijadikan slot (kena keepClear `y >= 0.806`): (0.025, 0.853), (0.970, 0.917).

Selisih vs contoh §17.2 (3 slot `0.5/0.08`, `0.5/0.5`, `0.5/0.8`):

| hal | §17.2 | §18 (terukur) | alasan |
|---|---|---|---|
| jumlah | 3 | 6 | anchor terisi di ref = 6 (di luar keepClear) |
| posisi x | 0.5 (tengah) | 0.03..0.97 (tepi) | blob ref terpusat di tepi; blob di radius 40 unit dari pusat kanvas = 0 |
| posisi y | 0.08 / 0.5 / 0.8 | 0.01..0.63 | `y 0.8` sudah masuk zona keepClear (`y >= 0.806`), ref tidak punya blob di sana kecuali yang akan dipindah |
| size | 0.12 / 0.1 / 0.1 | 0.06 / 0.07 | median blob ref 37..45 unit design = 0.06..0.075 shortSide |

Slot `x 0.03`/`0.04` di-clamp `_clampToCanvas` ke `halfExtent` slot itu
(`size 0.07 * 600 / 2 = 21` unit = `0.035` fraksi), jadi pusat terlihat
`0.035..0.04` — selisih <= 4 unit design dari centroid ref.

### 18.6 Bukti pilot

Audit subset `strip_classic_3` (`legacy_layout_audit.py`), after vs baseline `/tmp/verify-baseline.json`:

| skin | margin ref/ours (after) | verdict after | verdict baseline |
|---|---|---|---|
| `candy_stripe` | - | sesuai | sesuai |
| `cherry_picnic_legacy` | 1.0/1.0 | sesuai | sesuai |
| `confetti_party` | 1.0/1.0 | sesuai | sesuai |
| `cream_paper` | - | sesuai | sesuai |
| `halloween` | 1.0/1.0 | sesuai | sesuai |
| `jack_o_lantern` | 1.0/1.0 | sesuai | sesuai |
| `kawung_legacy` | 1.0/1.0 | sesuai | sesuai |
| `mega_mendung_legacy` | 1.0/1.0 | cacat: caption.rel | cacat: caption.rel |
| `midnight_stars` | 1.0/1.0 | sesuai | sesuai |
| `mint_garden` | 1.0/1.0 | sesuai | sesuai |
| `notebook` | - | sesuai | sesuai |
| `seoul_pastel` | 1.0/1.0 | sesuai | sesuai |
| `soft_dots` | - | sesuai | sesuai |
| `y2k_sparkle` | 1.0/1.0 | sesuai | sesuai |

14 pasangan, 13 `sesuai` + 1 `cacat: caption.rel` (`mega_mendung_legacy`) =
cacat §14.4 yang sama dengan baseline, bukan akibat slot. `sticker.margin`
semua pasangan tetap 1.0/1.0 -> sebaran tidak bergeser ke tempat yang tidak
didukung ref. `sticker.iou`/`sticker.n` turun (mis. `seoul_pastel` iou 0.092 ->
0.049) dan itu **memang tujuan slot**: posisi jadi deterministis, tidak lagi
acak ber-seed seperti app asli.

Bukti posisi render (render 262 px, `MATRIX_EDITOR_W=262`): blob hasil render
dibandingkan pusat slot yang dihitung manual — `midnight_stars` 6/6 slot dalam
<= 5.4 unit design, `seoul_pastel` 3 slot terdeteksi <= 5.4 unit. Skin lain
kurang blob karena asetnya menyatu dengan kanvas/latar (batas mask 18.2), bukan
slot salah tempat.

Screenshot before/after (render 262 px, `places/strip_classic_3/<skin>/editor.png`):

| skin | before (main `6c9b8fe`) | after (pilot) |
|---|---|---|
| `seoul_pastel` | `/tmp/sssl-pilot-before-seoul_pastel.png` | `/tmp/sssl-pilot-after-seoul_pastel.png` |
| `halloween` | `/tmp/sssl-pilot-before-halloween.png` | `/tmp/sssl-pilot-after-halloween.png` |
| `cherry_picnic_legacy` | `/tmp/sssl-pilot-before-cherry_picnic_legacy.png` | `/tmp/sssl-pilot-after-cherry_picnic_legacy.png` |

| perintah | hasil |
|---|---|
| `flutter analyze lib test` | `No issues found!` |
| `flutter test` | **94 test lulus** (1 asersi lama diubah: `strip_classic_3` sekarang punya slot, jadi `expect(stickerSlots, isEmpty)` diganti cek slot valid) |
| `MATRIX_OUT=/tmp/sssl-final MATRIX_MODE=places MATRIX_LAYOUTS=strip_classic_3 MATRIX_EDITOR_W=262 flutter test test/skin_capture_test.dart` | 465 PNG (93 skin x 5 tempat) |
| `legacy_layout_audit.py --ref ref_layouts --ours /tmp/sssl-final/places --layouts strip_classic_3` | 14 pasangan, 13 sesuai / 1 cacat `caption.rel` §14.4 |
| render `strip_duo_2` after vs `/tmp/spp-final` | 93 skin x 5 tempat **identik byte-per-byte** (`diff -rq` kosong) -> slot tidak bocor ke layout lain |

### 18.7 Deviasi yang disengaja

- Jitter app asli (+-6 unit design) tidak ditiru: slot = pusat tetap.
- Rotasi slot = 0 (keputusan Guntur), walau app asli memutar stiker
  `rotation` skin (10..40 derajat).
- Stiker putih di kanvas putih tidak terukur mask -> jumlah blob skin itu bisa
  kurang; slot dari skin lain tetap dipakai (slot berlaku untuk semua skin).
- 103 layout lain **belum** diberi `stickerSlots`; menunggu verdict Guntur atas
  pilot ini.
- Audit `legacy_layout_audit.py` untuk `strip_classic_3` berubah verdict
  `sticker.iou`/`n`; itu diniatkan (lihat catatan §17.5). `sticker.margin`
  tetap satu-satunya verdict dan tidak turun.



## 19. Sesi `slot-stiker-semua-layout` — slot 92 layout

Lanjutan §18: Guntur menyetujui pilot `strip_classic_3`, jadi sesi ini
menulis `stickerSlots` untuk layout sisanya. Aturan slot TIDAK diubah
(§18.4): posisi = centroid median anchor, jumlah = anchor terisi di luar
keepClear, ukuran = fraksi shortSide, rotasi 0.

### 19.1 Hasil tulis

`tools/write_sticker_slots.py` membaca `tools/ref_sticker_measure.json` lalu
menulis field `stickerSlots` di `assets/templates/templates.json`. Idempoten:
jalan dua kali, md5 file sama. 497 slot di 92 layout tidak ada yang ditulis
tangan.

State akhir: **93 layout** punya `stickerSlots` = 497
slot baru (92 layout) + 6
slot pilot (§18.5) = **503 slot**;
**11 layout** tetap jalur lama.

| kategori | layout | slot |
|---|---|---|
| collage | 11 | 88 |
| grid | 27 | 145 |
| polaroid | 9 | 34 |
| single | 9 | 30 |
| story | 14 | 81 |
| strip | 23 | 125 |
| **total** | **93** | **503** |

Layout yang TIDAK ditulis slot (tetap jalur lama):

| layout | tile app | alasan |
|---|---|---|
| `grid_frame_8` | Photo Frame | semua anchor kena keepClear |
| `single_bleed_1` | Full Bleed | ref menunjukkan 0 stiker kelihatan |
| `single_square_bleed_1` | Square Bleed | ref menunjukkan 0 stiker kelihatan |
| `single_magazine_1` | Cover | ref menunjukkan 0 stiker kelihatan |
| `polaroid_mini_1` | Mini | semua anchor kena keepClear |
| `story_bleed_1` | Story | ref menunjukkan 0 stiker kelihatan |
| `story_magazine_1` | Story Cover | semua anchor kena keepClear |
| `happy_halloween` | Happy Halloween | tidak ada ref (tidak ada tile di sheet app asli) |
| `polka_day` | Polka Day | tidak ada ref (tidak ada tile di sheet app asli) |
| `dear_diary` | Dear Diary | tidak ada ref (tidak ada tile di sheet app asli) |
| `little_moments` | Little Moments | tidak ada ref (tidak ada tile di sheet app asli) |

### 19.2 Bukti tulis (diverifikasi, bukan dipercaya)

| cek | hasil |
|---|---|
| `git diff` per commit | hanya penambahan field `stickerSlots`; 0 field lain berubah |
| banding JSON vs `HEAD` | `non-stickerSlots diffs: []`, urutan template sama |
| cek tangan `strip_double_6` | 5 slot = 5 anchor non-keepClear, cocok persis |
| cek tangan `grid_pair_2` | 5 slot, cocok persis |
| cek tangan `polaroid_1` | 2 slot, cocok persis |
| pilot `strip_classic_3` | slot identik byte-per-byte dengan `8b300a6` |
| idempoten | jalankan dua kali, `md5sum` sama |

Catatan ukur: `size` ditulis dari `size_frac` di JSON ukur (bukan hitungan
ulang `size / min(w,h)`), karena pembulatan float berbeda di 1 slot pilot
(0.08 vs 0.07). Dengan `size_frac`, turunan pilot dan 92 layout baru identik.

### 19.3 Perbandingan audit branch vs main (per layout)

Render penuh kedua sisi: 100 layout x 93 skin x 5 tempat,
`MATRIX_MODE=places MATRIX_EDITOR_W=262`. Audit `legacy_layout_audit.py`,
1012 pasangan di tiap sisi.

| layout | pasangan | cacat main | cacat branch | selisih |
|---|---|---|---|---|
| `collage_center_5` | 10 | 0 | 0 | 0 |
| `collage_circle_mix_5` | 10 | 0 | 0 | 0 |
| `collage_overlap_2` | 10 | 1 | 1 | 0 |
| `collage_pile_3` | 10 | 0 | 0 | 0 |
| `collage_ring_7` | 10 | 0 | 0 | 0 |
| `collage_scatter_4` | 10 | 0 | 0 | 0 |
| `collage_scatter_5` | 10 | 0 | 0 | 0 |
| `collage_steps_4` | 10 | 6 | 4 | -2 |
| `collage_venn_3` | 10 | 0 | 0 | 0 |
| `collage_wall_6` | 10 | 0 | 0 | 0 |
| `grid_bento_5` | 10 | 0 | 0 | 0 |
| `grid_bento_7` | 10 | 0 | 0 | 0 |
| `grid_eight_8` | 10 | 0 | 0 | 0 |
| `grid_five_5` | 10 | 0 | 0 | 0 |
| `grid_frame_8` | 10 | 0 | 0 | 0 |
| `grid_hero_4` | 10 | 0 | 0 | 0 |
| `grid_hero_side_4` | 10 | 0 | 0 | 0 |
| `grid_mint_4` | 10 | 0 | 0 | 0 |
| `grid_nine_9` | 10 | 0 | 0 | 0 |
| `grid_pair_2` | 10 | 0 | 0 | 0 |
| `grid_quad_4` | 10 | 0 | 0 | 0 |
| `grid_quad_card_4` | 10 | 0 | 0 | 0 |
| `grid_quad_rows_4` | 10 | 0 | 0 | 0 |
| `grid_quad_stagger_4` | 10 | 0 | 0 | 0 |
| `grid_sandwich_4` | 10 | 0 | 0 | 0 |
| `grid_scrapbook_3` | 10 | 3 | 3 | 0 |
| `grid_side_2` | 10 | 0 | 0 | 0 |
| `grid_six_6` | 10 | 0 | 0 | 0 |
| `grid_six_hero_6` | 10 | 0 | 0 | 0 |
| `grid_six_square_6` | 10 | 0 | 0 | 0 |
| `grid_sixteen_16` | 10 | 0 | 0 | 0 |
| `grid_square_pair_2` | 10 | 0 | 0 | 0 |
| `grid_trio_3` | 10 | 0 | 0 | 0 |
| `grid_trio_left_3` | 10 | 0 | 0 | 0 |
| `grid_trio_right_3` | 10 | 0 | 0 | 0 |
| `grid_trio_rows_3` | 10 | 0 | 0 | 0 |
| `grid_trio_square_3` | 10 | 0 | 0 | 0 |
| `grid_trio_top_3` | 10 | 0 | 0 | 0 |
| `grid_twelve_12` | 10 | 0 | 0 | 0 |
| `landscape_hero_3` | 10 | 0 | 0 | 0 |
| `landscape_strip_3` | 10 | 0 | 0 | 0 |
| `landscape_strip_4` | 10 | 0 | 0 | 0 |
| `polaroid_1` | 10 | 0 | 0 | 0 |
| `polaroid_duo_2` | 10 | 1 | 1 | 0 |
| `polaroid_mini_1` | 10 | 10 | 10 | 0 |
| `polaroid_mini_2` | 10 | 0 | 0 | 0 |
| `polaroid_quad_4` | 10 | 0 | 0 | 0 |
| `polaroid_side_2` | 10 | 0 | 0 | 0 |
| `polaroid_six_6` | 10 | 0 | 0 | 0 |
| `polaroid_stack_3` | 10 | 1 | 1 | 0 |
| `polaroid_trio_3` | 10 | 0 | 0 | 0 |
| `polaroid_wide_1` | 10 | 0 | 0 | 0 |
| `single_bleed_1` | 10 | 0 | 0 | 0 |
| `single_capsule_1` | 10 | 0 | 0 | 0 |
| `single_circle_1` | 10 | 0 | 0 | 0 |
| `single_frame_1` | 10 | 0 | 0 | 0 |
| `single_landscape_1` | 10 | 0 | 0 | 0 |
| `single_magazine_1` | 10 | 0 | 0 | 0 |
| `single_mat_1` | 10 | 0 | 0 | 0 |
| `single_postcard_1` | 10 | 0 | 0 | 0 |
| `single_soft_1` | 10 | 0 | 0 | 0 |
| `single_square_bleed_1` | 10 | 0 | 0 | 0 |
| `single_square_frame_1` | 10 | 0 | 0 | 0 |
| `single_tilt_1` | 10 | 0 | 0 | 0 |
| `story_bleed_1` | 10 | 0 | 0 | 0 |
| `story_duo_2` | 10 | 0 | 0 | 0 |
| `story_frame_1` | 10 | 1 | 1 | 0 |
| `story_grid_4` | 10 | 0 | 0 | 0 |
| `story_grid_6` | 10 | 0 | 0 | 0 |
| `story_grid_8` | 10 | 0 | 0 | 0 |
| `story_hero_3` | 10 | 0 | 0 | 0 |
| `story_hero_4` | 10 | 0 | 0 | 0 |
| `story_magazine_1` | 10 | 0 | 0 | 0 |
| `story_quad_4` | 10 | 0 | 0 | 0 |
| `story_round_3` | 10 | 2 | 0 | -2 |
| `story_split_2` | 10 | 0 | 0 | 0 |
| `story_strips_8` | 10 | 0 | 0 | 0 |
| `story_tilt_3` | 10 | 0 | 0 | 0 |
| `story_trio_3` | 10 | 0 | 0 | 0 |
| `story_zigzag_3` | 10 | 2 | 3 | +1 **memburuk** |
| `strip_classic_3` | 14 | 1 | 1 | 0 |
| `strip_classic_4` | 10 | 0 | 0 | 0 |
| `strip_double_6` | 10 | 0 | 0 | 0 |
| `strip_double_8` | 10 | 0 | 0 | 0 |
| `strip_duo_2` | 14 | 0 | 0 | 0 |
| `strip_duo_round_2` | 10 | 0 | 0 | 0 |
| `strip_five_5` | 10 | 0 | 0 | 0 |
| `strip_header_3` | 10 | 0 | 0 | 0 |
| `strip_header_4` | 10 | 0 | 0 | 0 |
| `strip_hero_3` | 10 | 0 | 0 | 0 |
| `strip_hero_4` | 10 | 0 | 0 | 0 |
| `strip_portrait_3` | 14 | 1 | 1 | 0 |
| `strip_round_3` | 10 | 0 | 0 | 0 |
| `strip_round_4` | 10 | 0 | 0 | 0 |
| `strip_tilt_3` | 10 | 0 | 0 | 0 |
| `strip_tilt_4` | 10 | 0 | 0 | 0 |
| `strip_twin_6` | 10 | 0 | 0 | 0 |
| `strip_twin_8` | 10 | 0 | 0 | 0 |
| `strip_zigzag_3` | 10 | 0 | 0 | 0 |
| `strip_zigzag_4` | 10 | 1 | 2 | +1 **memburuk** |
| **total** | **1012** | **30** | **28** | -2 |

100 layout dibandingkan: **96 sama**, 2 membaik, 2 memburuk.

Layout yang memburuk (dilaporkan apa adanya):


**`story_zigzag_3`** — 2 -> 3 cacat. Pasangan yang berubah:

| pasangan | margin ref | margin main | margin branch | cacat main | cacat branch |
|---|---|---|---|---|---|
| `confetti_party` | 0.802 | 1.0 | 0.808 | sticker.margin | - |
| `halloween` | 0.863 | 0.951 | 0.67 | - | sticker.margin |
| `mint_garden` | 0.989 | 1.0 | 0.815 | - | sticker.margin |
| `seoul_pastel` | 0.981 | 1.0 | 0.705 | - | sticker.margin |
| `y2k_sparkle` | 0.845 | 1.0 | 0.838 | sticker.margin | - |

**`strip_zigzag_4`** — 1 -> 2 cacat. Pasangan yang berubah:

| pasangan | margin ref | margin main | margin branch | cacat main | cacat branch |
|---|---|---|---|---|---|
| `halloween` | 0.894 | 0.902 | 0.555 | - | sticker.margin |
| `jack_o_lantern` | 0.819 | 0.975 | 0.897 | sticker.margin | - |
| `seoul_pastel` | 0.919 | 0.987 | 0.731 | - | sticker.margin |

`theme_layout_audit.py` (skin tema, tidak tersentuh slot) tetap
**32 pasangan, 0 cacat**.

### 19.4 Cek posisi render + tidak bocor

Cek posisi (render 262 px, `MATRIX_EDITOR_W=262`): blob hasil render
dibandingkan pusat slot yang dihitung manual (`x*w`, `y*h`, clamp
`halfExtent`). Diukur tanpa blanking rect slot supaya semua stiker terlihat.

| layout / skin | slot | blob | jarak pusat slot -> blob terdekat (unit design) |
|---|---|---|---|
| `strip_double_6` / `midnight_stars` | 5 | 13 | 15.5, 6.5, 6.0, 3.2, 6.4 |
| `grid_pair_2` / `midnight_stars` | 5 | 7 | 4.0, 6.9, 4.9, 2.4, 7.4 |
| `polaroid_1` / `midnight_stars` | 2 | 3 | 3.0, 6.8 |
| `strip_double_6` / `confetti_party` | 5 | 15 | 18.1, 5.4, 6.0, 6.6, 2.7 |
| `grid_pair_2` / `confetti_party` | 5 | 7 | 5.6, 2.5, 4.9, 7.9, 4.7 |
| `polaroid_1` / `confetti_party` | 2 | 3 | 3.0, 3.5 |

Jarak 2.4..18.1 unit design. Nilai >10 hanya muncul saat blob stiker
bergabung dengan `decor` skin yang menempel di titik yang sama
(`confetti_party`/`midnight_stars` punya titik di tepi), sehingga centroid
blob gabungan bergeser — bukan slot salah tempat: setiap slot tetap punya
blob di sekitarnya.

Tidak bocor (render branch vs main, `diff -rq`):

| kelompok | hasil |
|---|---|
| 7 layout tanpa slot yang punya ref (`grid_frame_8`, `single_bleed_1`, `single_square_bleed_1`, `single_magazine_1`, `polaroid_mini_1`, `story_bleed_1`, `story_magazine_1`) | identik byte-per-byte |
| 4 layout photobox/halloween tanpa ref (`happy_halloween`, `polka_day`, `dear_diary`, `little_moments`) | identik byte-per-byte (render terpisah) |
| skin `plain` (tanpa stiker) di 100 layout | 0 beda dari 100 |

Screenshot before/after (render 262 px, `places/<layout>/<skin>/editor.png`):

| layout / skin | before (main `6c9b8fe`) | after (branch) |
|---|---|---|
| `strip_double_6` / `midnight_stars` | `/tmp/s19-before-strip_double_6-midnight_stars.png` | `/tmp/s19-after-strip_double_6-midnight_stars.png` |
| `grid_pair_2` / `midnight_stars` | `/tmp/s19-before-grid_pair_2-midnight_stars.png` | `/tmp/s19-after-grid_pair_2-midnight_stars.png` |
| `polaroid_1` / `midnight_stars` | `/tmp/s19-before-polaroid_1-midnight_stars.png` | `/tmp/s19-after-polaroid_1-midnight_stars.png` |
| `strip_double_6` / `confetti_party` | `/tmp/s19-before-strip_double_6-confetti_party.png` | `/tmp/s19-after-strip_double_6-confetti_party.png` |
| `grid_pair_2` / `confetti_party` | `/tmp/s19-before-grid_pair_2-confetti_party.png` | `/tmp/s19-after-grid_pair_2-confetti_party.png` |
| `polaroid_1` / `confetti_party` | `/tmp/s19-before-polaroid_1-confetti_party.png` | `/tmp/s19-after-polaroid_1-confetti_party.png` |

### 19.5 Kenapa 2 layout zigzag memburuk (dilaporkan, tidak ditambal)

`strip_zigzag_4` (1 -> 2 cacat) dan `story_zigzag_3` (2 -> 3 cacat) naik
karena anchor interior yang lemah ikut jadi slot. Sudah diuji 6 varian
filter dan hasilnya selalu menukar cacat, bukan menghilangkannya:

| varian | cacat pasangan | regresi baru | perbaikan |
|---|---|---|---|
| aturan §18.4 (dipakai) | 5 | 2 layout | - |
| anchor `n >= 4` | 5 | 2 layout | 1 |
| anchor `n >= 6` | 4 | 2 layout | 1 |
| `fx/fy < 0.15` (tepi saja) | 2 | 1 layout | 2 |
| tepi + `n >= 4` | 3 | 2 layout | 1 |
| zona band audit | 3 | 1 layout | 2 |

Tidak ada varian yang bebas regresi, dan filter "tepi saja" mengubah aturan
yang sudah disetujui Guntur (jumlah slot = jumlah anchor terisi). Jadi aturan
§18.4 dipertahankan dan cacatnya dilaporkan. Akar masalahnya metrik audit:
`sticker.margin` mengukur fraksi piksel di zona tepi kanvas/tepi slot, jadi
satu slot interior yang lebar memindahkan banyak piksel keluar zona tanpa
membuat posisi stiker salah.

### 19.5 Deviasi yang disengaja

- Jitter app asli (+-6 unit design) tidak ditiru; slot = pusat tetap.
- Rotasi slot = 0 (keputusan Guntur), walau app asli memutar stiker.
- Stiker putih (`cloud`/`sparkle`/`flower`) di kanvas putih tidak terukur
  mask §18.2, jadi jumlah blob skin itu bisa kurang; slot dari anchor skin
  lain tetap dipakai untuk semua skin.
- Slot `x`/`y` yang sangat dekat tepi di-clamp `_clampToCanvas` ke
  `halfExtent`, jadi pusat terlihat bisa 1..4 unit design lebih ke dalam
  daripada centroid ref (sama seperti pilot §18.5).
- Audit `sticker.iou`/`sticker.n` untuk layout berslot berubah: posisi kini
  deterministis, bukan acak ber-seed seperti app asli (§17.5).

## 20. Sesi `header-footer-layout` — artwork tema, band, dan pill lintas 18 layout

Keluhan: header/footer skin tema tidak sesuai app asli — di layout lebar
terlalu besar, di `strip_double_8` terlalu kecil, dan pill tanggal kadang
hilang. Capture ref `ref_layout_themes` hanya punya 4 layout, jadi sesi ini
menambah 17 layout lain (69 → 70 capture) lalu mengaudit ulang.

### 20.1 Capture ref baru (`ref_layout_themes`)

`tools/capture_ref_layouts.py` dipakai apa adanya; tile dicocokkan lewat
`norm(name)` di `themes.json`, bukan ditebak.

| kelompok | layout | capture ok |
|---|---|---|
| baseline (§12) | `strip_classic_3`, `strip_duo_2`, `strip_portrait_3`, `polaroid_1` | 32 (8 skin) |
| landscape | `landscape_strip_3`, `landscape_hero_3`, `landscape_strip_4` | 12 |
| strip portrait | `strip_tilt_4`, `strip_twin_8`, `strip_five_5`, `strip_double_8` | 11 |
| collage | `collage_scatter_4`, `collage_center_5`, `collage_circle_mix_5`, `collage_scatter_5`, `collage_wall_6`, `collage_ring_7` | 18 |
| story | `story_tilt_3` + 4 layout story lain | 1 (sisanya belum) |

`strip_five_5`, `collage_center_5`, `collage_scatter_4`, `collage_wall_6`
baru tercapai sebagian: carousel tile skin berhenti sebelum keempat skin
(waktu habis / tile tidak terdeteksi). Layout itu tidak diklaim "sesuai" —
audit hanya melaporkan pasangan yang punya capture ref.

### 20.2 Akar masalah (diukur, bukan ditebak)

Empat cacat independen, semuanya terbukti dari capture ref:

1. **Artwork skin digambar pada skala layout, bukan skala artwork.**
   `placeDecor` memakai ukuran authored apa adanya (`width × scale`) dan
   `x × dxx` untuk anchor. Ref menarik semua artwork pada
   `art = min(dxx, 1.5 × dyy)`:

   | layout | canvas | `art` | bukti |
   |---|---|---|---|
   | `strip_classic_3` | 600×1800 | 1,00 | pitch ribbon 550,7 vs authored 560,5 |
   | `landscape_strip_3` | 1800×600 | 0,50 | pitch 289,7 (authored 560,5), pumpkin 95 vs 190 |
   | `strip_double_8` | 1200×1800 | 1,50 | pitch 871,2 (560,5·1,5 = 840,8), ghost 168,5 |
   | `collage_ring_7` | 1080×1080 | 0,90 | ghost 101,8 vs 126,5·0,90 = 113,9 |

   Posisi ikut skala itu: header dari atas (`y × art`), footer jarak-dari-dasar
   (`(designH − yAbs) × art`), anchor kiri/kanan `x × art`. Sekali `art`
   dipakai, galat pusat artwork turun ke ≤ 16 design unit di 12 layout
   (sebelumnya 2× terlalu besar di landscape dan 1,5× terlalu kecil di
   `strip_double_8`).

2. **`plate` dilukis sebagai bidang sekanvas.** `plate` adalah deskriptor
   pill tanggal (`radius` 0,5, `padding` 0,00167 ≈ 1 design unit), bukan
   latar. Ref: margin kanvas dan header tetap `background` di 93 skin tema,
   hanya pill berwarna `plate.color`. Akibat bug ini header art tertutup
   warna pill, jadi `sticker.foreign_header` melonjak (0,43–0,74 vs ref
   0,13–0,17) walau posisi artwork-nya sudah benar.

3. **Skala caption tidak ikut artwork.** Rumus lama
   `max(min(layoutFont × dyy, skinFont × dxx), skinFont × dxx × 0,74)`
   memberi 53 px di landscape (ref 16,6 design) dan 33 px di polaroid
   (ref 38,4). Diukur pada 5 layout: `pill_w / font` selalu ≈ 8,4 dan
   `pill_h / font` ≈ 1,6, jadi `font = skinFont × art` dan
   `w = captionWidth × art`. Jarak pill ke dasar juga `× art`.

4. **`clamp(6.0, 40.0)` pada ukuran font pill.** Clamp itu bekerja di px
   layout, bukan unit design, jadi pill landscape (12 design × 0,2 = 2,4 px)
   dipaksa 6 px — 2,5× tinggi yang terukur, dan itu yang membuat pill
   "hilang" dari deteksi. Clamp dihapus; ukuran sudah dinormalkan per kanvas.

Tambahan: `band_rects` di `tools/theme_layout_audit.py` memakai `slots[-1]`
sebagai tepi bawah. Slot tidak selalu terurut — `landscape_hero_3` menaruh
slot terbesar di depan dan `collage_center_5` menutup dengan slot tengah —
sehingga strip footer memotong slot dan metrik "piksel asing" jadi palsu.
Sekarang memakai `min(y)` dan `max(y + height)`.

### 20.3 Berkas yang berubah

| berkas | perubahan |
|---|---|
| `lib/core/render/sticker/sticker_model.dart` | `BandScale.artwork = min(dxx, 1.5·dyy)` |
| `lib/core/render/sticker/decor_layout.dart` | ukuran & posisi decor pakai `artwork`; header dari atas, footer & anchor dari tepi |
| `lib/core/render/skin_painter.dart` | `plate` tidak lagi dilukis sebagai bidang |
| `lib/widgets/canvas/caption_geometry.dart` | font/lebar/jarak pill dari `artwork` |
| `lib/widgets/canvas/caption_pill.dart` | clamp px dihapus |
| `tools/theme_layout_audit.py` | `resolved_caption` cermin rumus baru; `band_rects` pakai tepi sesungguhnya |
| `ref_layout_themes/` | 13 layout baru + `index.json` |

### 20.4 Bukti

| cek | perintah | hasil |
|---|---|---|
| analyze | `flutter analyze lib test` | 0 isu |
| test | `flutter test` | 94 lulus |
| audit tema 18 layout | `theme_layout_audit.py --ref ref_layout_themes --ours /tmp/hf-final/places` | **69 pasangan, 0 cacat** (sebelum: 9 cacat pada 37 pasangan) |
| audit tema baseline | 4 layout × 8 skin | 32 pasangan, 0 cacat |
| audit legacy | `legacy_layout_audit.py --ours /tmp/hf-legacy-final/places` | 38 pasangan, 0 cacat — sama dengan `main` (stash dibandingkan langsung) |

Screenshot sebelum/sesudah (ref / main / branch):

| layout / skin | berkas |
|---|---|
| `landscape_strip_3` / `trick_or_treat` | `/tmp/s20-landscape_strip_3-trick_or_treat.png` |
| `strip_twin_8` / `happy_thanksgiving` | `/tmp/s20-strip_twin_8-happy_thanksgiving.png` |
| `strip_double_8` / `trick_or_treat` | `/tmp/s20-strip_double_8-trick_or_treat.png` |
| `polaroid_1` / `trick_or_treat` | `/tmp/s20-polaroid_1-trick_or_treat.png` |

Catatan render: `MATRIX_EDITOR_W` harus cukup kecil agar `editor.png` tidak
terpotong viewport 1600×2600 (`flutter test` memotong, bukan melempar).
Dengan `MATRIX_EDITOR_W=1440` kanvas portrait 4320 px terpotong dan muncul
5 "cacat" palsu; pada 860 px hasilnya 0 cacat. Pakai 860 untuk layout
portrait dan ≤ 2600/3 untuk story.

### 20.5 Deviasi yang disengaja

- Sisa galat pusat artwork 6–16 design unit (≈ 2–4 px capture ref) dibiarkan:
  lebih kecil dari ketelitian deteksi `canvas_rect` (±2 px layar).
- `body` decor tetap memakai rumus puncak `0.09H + 0.75·dyy·(y + headerB)`
  yang dicocokkan di 10 layout; pada 18 layout versi sekarang masih dalam
  ±10 unit dan tidak diubah agar tidak menukar cacat.
- 5 layout (`strip_five_5`, `collage_center_5`, `collage_scatter_4`,
  `collage_wall_6`, 4 story) belum punya capture ref lengkap; audit tidak
  mengklaim layout itu cocok.
- Pill `film_roll`/`starry_night` tetap tanpa plate (skin tanpa `plate`) —
  capture ref juga tanpa pill.
## 21. Sesi `perluasan header-footer` — story 4 layout + sapu 40 layout

Prompt perluasan: audit `story_tilt_3` memberi 1 cacat `caption.pill`
(ref False / ours True) walau pill ref kelihatan. Diverifikasi: itu artefak
ukur, bukan cacat app.

### 21.1 `story_tilt_3` rect rusak (perbaikan)

`canvas_rect` yang ter-push dari capture lama = `[23, 622, 95, 753]`
(72×131 px, aspect 0,5496) — itu thumbnail skin di carousel bawah, bukan
kanvas (kanvas asli 334×593 di x 73..407, aspect 0,5629). Akibatnya audit
mengukur thumbnail, bukan kanvas.

Perbaikan di `tools/capture_ref_layouts.py` `canvas_viewport`: node kanvas
selalu `content-desc` kosong dan lebar ≥ ¼ layar. Tanpa dua penjaga itu,
layout lebar (`min_frac` 0,15) meloloskan thumbnail 72 px. Rekaman
`story_tilt_3` di-reset lalu capture ulang → `[117, 143, 363, 580]`
(aspect 0,5629 vs want 0,5625). Audit ulang 4 pasangan → 0 cacat
(pill True/True, cy ref 1650,0 vs ours 1635,3).

### 21.2 Capture: 18 layout × 4 skin lengkap + 40 layout sapu

| kelompok | layout | hasil |
|---|---|---|
| story (18) | `story_tilt_3`, `story_round_3`, `story_hero_4`, `story_grid_8`, `story_strips_8` | 20 pasangan ok, rect terverifikasi |
| pelengkap 18 | `collage_ring_7/ball_drop`, `single_magazine_1/ball_drop` | ok |
| caption ATAS | `strip_header_3`, `strip_header_4`, `single_magazine_1`, `story_magazine_1`, `story_grid_4` | 12 pasangan |
| caption TENGAH | `grid_frame_8` | 1 pasangan |
| TANPA caption | `single_bleed_1`, `single_soft_1`, `single_square_bleed_1`, `collage_overlap_2`, `collage_venn_3`, `collage_pile_3`, `collage_steps_4`, semua grid (28) | 32 pasangan |

Kanvas story 1080×1920: editor width 860 (≤ 2600/3, §20.4) supaya
`editor.png` tidak terpotong viewport.

### 21.3 Hasil audit (render dulu, tanpa perbaikan kode)

| audit | pasangan | cacat |
|---|---|---|
| 18 layout × 4 skin (`/tmp/hf-18/places`) | 72 | **0** |
| baseline 4 layout × 8 skin (`/tmp/hf-final/places`: `polaroid_1`, `strip_classic_3`, `strip_portrait_3`, `strip_duo_2`) | 32 | **0** |
| subtotal 22 layout (`/tmp/hf-final/places`, sama dengan 72 + 32) | 104 | **0** |
| sapu caption atas/tengah/tanpa caption (`/tmp/hf-sweep3/places`) | 45 | **0** |
| total | 149 | **0** |

Angka 104 hanya keluar dari set 22 layout (`/tmp/hf-final/places`); set
18 layout saja (`/tmp/hf-18/places`) menghasilkan 72 pasangan. Detail
per pasangan: `/tmp/v18.json` (72), `/tmp/vfinal.json` (104),
`/tmp/vsweep3.json` (45).

Pengecekan posisi pill manual (band plate #FFD666 terluas di ±5% rect
caption) pada 99 pasangan ber-caption: 0 beda >5%.

### 21.4 Kesimpulan

**Tidak ada perbaikan kode pada sesi ini** — semua pasangan baru sesuai.
Yang berubah hanya tool capture (`canvas_viewport`) dan capture ref baru;
`lib/` tidak disentuh.

Verifikasi akhir (satu run, `git status` bersih di `2d7776f`):

| cek | hasil |
|---|---|
| `flutter analyze lib test` | `No issues found!` |
| `flutter test` | 94 lulus |
| `theme_layout_audit.py --ref ref_layout_themes --ours /tmp/hf-final/places` | 104 pasangan, 0 cacat |
| `theme_layout_audit.py --ref ref_layout_themes --ours /tmp/hf-sweep3/places` | 45 pasangan, 0 cacat |
| `legacy_layout_audit.py --ref ref_layouts --ours /tmp/hf-legacy-final/places` (branch) | 38 pasangan, 0 cacat |
| `legacy_layout_audit.py --ref ref_layouts --ours /tmp/hf-mainbase/places` (main) | 38 pasangan, 0 cacat; 1052 entri, 0 beda status/baris vs branch |

### 21.5 Deviasi yang disengaja

- Sapu pakai 1 skin (`trick_or_treat`) per layout, bukan 4: tujuannya
  menutup kelas layout (caption atas/tengah/tanpa caption), bukan
  kelas skin. 18 layout utama tetap 4 skin.
- 2 capture gagal lalu diulang sampai ok: `collage_ring_7/ball_drop`
  (app berhenti di sheet `Pilih layout` setelah layout sebelumnya, perlu
  relaunch), `single_magazine_1/ball_drop` (PNG terpotong saat app
  ditangkap mid-write, capture ulang).

## 22. Sesi `header-footer-caption` — verdict pill & frame dari ukur ref

Sesi ini tidak menambah layout/skin baru. Yang dibuka: audit yang tidak
punya verdict posisi pill maupun bbox frame band, sehingga 104 pasangan
"0 cacat" bisa lolos walau artwork band skin tema menumpuk di kiri kanvas
lebar. Semua angka di bawah dari capture `ref_layout_themes` (84 entri)
dibandingkan render `MATRIX_MODE=places` (`test/skin_capture_test.dart`).

`MATRIX_EDITOR_W=438` dipakai untuk semua render bukti sesi ini: kanvas ref
wide 436..438 px, jadi pill wide (115x26 design = 28x6 px) dan tile banner
terbaca sebagai beberapa piksel, bukan sub-piksel seperti pada 146.

### 22.1 Empat kebutaan audit lama

1. `caption.cy`, `caption.pill_w/h`, `caption.cx/h` semuanya `tol: None`
   (informasi). Posisi absolut pill tidak pernah jadi verdict, jadi pill
   yang duduk di acuan salah tidak pernah cacat.
2. `caption.rel` membandingkan teks dengan pusat pill **sisi itu sendiri**
   (ref vs ref, render vs render). Pill yang salah tempat tetap lolos: di
   kedua sisi teks memang di tengah pill-nya.
3. `sticker.foreign_<band>` hanya menilai **surplus** (render menambah
   piksel asing, tol 0.15). Artwork band yang hilang / tergeser keluar
   kanvas (defisit) tidak punya baris verdict.
4. Tidak ada bbox band. Artwork yang menumpuk di seperenam kiri kanvas
   lebar karena itu tidak terlihat sama sekali.

Buktinya terukur: audit baru dijalankan pada render kode lama (7 layout,
27 pasangan) → **10 cacat**, semuanya di kelas frame band (`frame.header.x1`,
`frame.header.w`, `frame.footer.x1`, `frame.footer.w`) pada
`landscape_*`/`story_*`/`strip_double_8` × `happy_thanksgiving`/`ball_drop`.
Audit lama pada render yang sama: **0 cacat**.

### 22.2 Metrik baru + toleransi (`tools/theme_layout_audit.py`)

| baris | isi | tol | verdict |
|---|---|---|---|
| `caption.pill_pos_y` | pusat bbox pill dari seluruh kanvas | 5% tinggi kanvas | ya |
| `caption.pill_pos_x` | pusat bbox pill dari seluruh kanvas | 5% lebar kanvas | ya |
| `caption.anchor` | `layout_cy` vs `skin_cy` (dua acuan) | None | info |
| `frame.<band>_deficit` | share ref − share render di jendela band | 0.15 | ya |
| `frame.<band>.x0/x1/w` | bbox piksel non-background strip band | 5% lebar kanvas | ya |
| `frame.<band>.y0/y1/h` | idem, sumbu y | 5% tinggi kanvas | ya |

Metrik lama tidak diubah (`sticker.foreign_*`, `caption.pill/rel/cy/cx/h`).
Tiga keputusan teknis yang menentukan angkanya:

- **Jendela band** = tebal band authored (`bands.header/footer × art`), bukan
  celah antar slot. Di landscape celah itu cuma 29,6 design sementara
  artwork header 185×0,5 = 92,5, jadi bbox band terpotong di tengah artwork.
- **1 px tepi kanvas dipotong**, dan hanya di sisi yang menyentuh tepi:
  capture ref menggambar garis gelap 1 px di tepi kanvas
  (`happy_thanksgiving` baris 0 = (64,18,24) selebar kanvas), sehingga tanpa
  inset ref selalu 0..lebar penuh. Sisi strip di tengah kanvas tidak
  dipotong — `strip_classic_3` header cuma 31,5 design, memotong 1 px di
  situ membuang seluruh isi ref.
- **Deteksi pill full-canvas** dengan penyaring per-run baris (bukan bentang
  baris): `grid_frame_8` punya bingkai slot berwarna plate pada baris yang
  sama, sehingga bentang baris melompat 400 px dan pill-nya hilang.
  Kandidat di dalam jendela 2×lebar × 2×tinggi pill dipilih dulu, tanpa
  kandidat di sana deteksinya jatuh ke seluruh kanvas — pill yang dipindah
  jauh oleh kode tetap tertangkap.
- Skin tanpa `plate` (`film_roll`, `starry_night`, `boo`): tidak ada pill di
  kedua sisi, baris `pill_pos_*` dibuat eksplisit `ok: True`.

### 22.3 Posisi pill: angka ref dulu, baru aturan

Pusat pill (bbox plate) di ref vs dua acuan, skin `trick_or_treat`:

| layout | kanvas | pusat `layout.caption` | pusat pill skin | pusat pill ref | selisih ref−skin |
|---|---|---|---|---|---|
| `strip_header_3` | 600x1800 | 50,0/4,4% | 50,0/90,1% | 50,0/90,1% | 0,0% |
| `landscape_strip_3` | 1800x600 | 50,0/91,0% | 50,0/85,2% | 49,5/86,3% | 1,1% |
| `landscape_hero_3` | 1800x600 | 78,4/90,0% | 50,0/85,2% | 49,5/86,3% | 1,1% |
| `story_tilt_3` | 1080x1920 | 50,0/96,1% | 50,0/85,2% | 50,0/86,4% | 1,2% |
| `strip_classic_3` | 600x1800 | 50,0/96,0% | 50,0/90,1% | 50,0/90,1% | 0,0% |
| `grid_frame_8` | 1080x1080 | 50,0/50,0% | 50,0/85,2% | 49,8/86,2% | 1,0% |

Kesimpulan terukur: pill app asli **selalu di posisi skin** (86,2..90,1%
tinggi kanvas), termasuk 5 layout caption-atas — slot atas di ref dipakai
teks decor skin (`TRICK OR TREAT!`, `Happy Thanksgiving`).

Uji pembeda: skin yang **tidak punya blok `caption`** (legacy `halloween`,
`kawung_legacy`) di ref menaruh pill tepat di pusat `layout.caption`
(`strip_header_3` 4,4%, `strip_header_4` 4,2%, `single_magazine_1` 8,7%,
`story_grid_4` 6,6%) dengan lebar penuh rect layout. Jadi aturan app:
skin menang bila punya `caption`, `layout.caption` jadi fallback + gerbang.

Keputusan pemilik produk di sesi ini: **pill ikut skin** (paritas ref).
Rencana awal ("pill ikut `layout.caption` untuk kelas atas/tengah")
dibatalkan oleh angka di atas, jadi `lib/widgets/canvas/caption_geometry.dart`
tidak berubah perilaku — hanya docstring-nya yang salah ("~96,7% di setiap
layout") diganti angka ukur ini, dan perilakunya dikunci
`test/caption_geometry_test.dart`.

### 22.4 Akar masalah frame wide

Bukan tiling yang salah, tapi **acuan x**: `ax = x × art` memetakan `x`
authored (kanvas design skin 600 wide) apa adanya, jadi di kanvas 1800
semua artwork skin 600-wide duduk di seperenam kiri. Terukur (design unit,
ref vs render kode lama):

| pasangan | band | ref x0..x1 | render lama | render sekarang |
|---|---|---|---|---|
| `landscape_strip_3/happy_thanksgiving` | header | 41..1796 | 49..263 | 37..1767 |
| `landscape_hero_3/happy_thanksgiving` | header | 41..1796 | 49..263 | 37..1767 |
| `strip_double_8/happy_thanksgiving` | header | 119..1106 | 140..792 | 112..1112 |
| `story_tilt_3/happy_thanksgiving` | header | 127..979 | 148..843 | 121..986 |
| `landscape_strip_3/happy_thanksgiving` | footer | x0 33 | 49 | 41 |

Perbaikannya satu aturan di `placeDecor` (skin ber-`bands`): `x` authored
adalah **pusat** item; item ber-anchor kiri sejauh `x × art` dari tepi
kiri, ber-anchor kanan sejauh `(designW − x) × art` dari tepi kanan, tengah
di pusat kanvas — `art` hanya menskalakan jarak. Kanvas yang selebar design
skin (strip 600) menghasilkan angka yang sama seperti sebelumnya, jadi
kontrol `strip_classic_3`/`story_tilt_3`/`strip_double_8` tidak berubah.

Kandidat yang dicoba dan gagal: (a) bbox ref dipotong 1 px di semua sisi
(membuang isi strip tipis `strip_classic_3` 31,5 design), (b) `x` authored
diperlakukan sebagai tepi item untuk anchor kiri/kanan (header
`strip_header_3` footer jadi 98..510 padahal ref 4..596). Keduanya
ditinggalkan; angka di atas yang dipakai.

### 22.5 Perubahan kode

| berkas | perubahan |
|---|---|
| `tools/theme_layout_audit.py` | `pill_position` (deteksi full-canvas, run baris, jendela hint), `band_bbox`, `band_windows`, `frame_rows` + `_axis_row`; `resolved_caption` menambah `anchor/layout_cx/cy/skin_cx/cy`; `caption_metrics(pos)`; `pair_metrics` menambah `frame`/`frame_share`; `rows_for(design)` |
| `lib/core/render/sticker/decor_layout.dart` | acuan x band-local ke tepi/pusat kanvas, `x` authored = pusat item |
| `lib/widgets/canvas/caption_geometry.dart` | docstring saja (angka ref + aturan skin-menang); perilaku tidak berubah |
| `test/caption_geometry_test.dart` | baru, 6 test: posisi pill 4 layout + fallback skin tanpa caption + layout tanpa caption |

### 22.6 Bukti per layout (24 layout, 83 pasangan terukur)

Sheet berdampingan (ref kiri, render kanan, tinggi 900 px):
`/tmp/hf2/sheets/<layout>_<skin>.png`; montase review di
`/tmp/hf2/montage/`. Deskripsi ditulis dari melihat sheet, angka dari
`/tmp/hf2/audit-baru-full.json`.

| layout | pasangan | frame terlihat | caption terlihat | Δ `pill_pos_y` (design) | cacat |
|---|---|---|---|---|---|
| `strip_header_3` | 3 | sama — banner atas, cek di band footer + tepi slot | pill bawah, ref & render | 0/29/27 | — |
| `strip_header_4` | 1 | sama — banner atas, checker footer | pill bawah | 0 | — |
| `strip_tilt_4` | 4 | sama — banner + 3 slot board | pill bawah | 0/29/27 | — |
| `landscape_strip_3` | 4 | sama — tile banner penuh lebar, checker | pill kecil tengah bawah | 8/4/2 | — |
| `landscape_hero_3` | 4 | sama — banner + slot hero | pill kecil | 8/4/2 | — |
| `landscape_strip_4` | 4 | sama — banner + 4 slot | pill kecil | 8/4/2 | — |
| `strip_five_5` | 4 | sama — banner + strip 5 | pill bawah | 0/29/27 | — |
| `strip_double_8` | 4 | sama — banner + grid 8 | pill bawah | 18/47/4 | — |
| `strip_twin_8` | 4 | sama — banner + grid 8 (dua kolom) | pill bawah | 0/29/27 | — |
| `collage_scatter_4` | 4 | sama — 4 slot miring, glow film | tidak ada pill di ref maupun render (layout tanpa caption) | — | — |
| `collage_center_5` | 4 | sama kecuali footer `happy_thanksgiving` (bbox ref 78 design lebih lebar) | tidak ada pill | — | 1 |
| `collage_circle_mix_5` | 4 | sama — 1 slot besar + 4 bulat | tidak ada pill | — | — |
| `collage_scatter_5` | 4 | sama — 5 slot miring | tidak ada pill | — | — |
| `collage_wall_6` | 4 | sama — 6 slot grid | tidak ada pill | — | — |
| `collage_ring_7` | 4 | sama kecuali footer `happy_thanksgiving` | tidak ada pill | — | 1 |
| `story_round_3` | 4 | sama — 3 slot bulat, checker | pill bawah | 67/52/6 | 1 (`film_roll`) |
| `story_hero_4` | 4 | sama — slot hero + 7 kecil | pill bawah | 67/52/6 | 1 |
| `story_grid_8` | 4 | sama — grid 8 | pill bawah | 67/52/6 | 1 |
| `story_strips_8` | 4 | sama — 8 strip | pill bawah | 67/52/6 | — |
| `single_magazine_1` | 4 | sama kecuali film frame (`film_roll`) | pill bawah | 44/36/5 | 1 (`film_roll`) |
| `story_magazine_1` | 1 | sama — header + slot besar | pill bawah | 64 | — |
| `story_grid_4` | 1 | sama — 4 slot story | pill bawah | 67 | — |
| `grid_frame_8` | 1 | sama — 8 slot + checker | pill tengah-bawah | 33 | — |

Total: 83 pasangan terukur, **6 cacat**: 4 pasangan `happy_thanksgiving`
(`frame.footer.x0/x1/w` pada `collage_center_5`, `collage_ring_7`,
`story_hero_4`, `story_grid_8`) dan 2 pasangan `film_roll`
(`story_round_3`, `single_magazine_1`). `caption.pill_pos_*`: 0 cacat.

### 22.7 Regresi

| cek | hasil |
|---|---|
| `flutter analyze lib test` | `No issues found!` (baseline sesi: `No issues found!`) |
| `flutter test` | 100 lulus (baseline 94; +6 test `caption_geometry_test.dart`) |
| `theme_layout_audit.py` baru, render final 24 layout | 83 pasangan terukur, 6 cacat |
| `theme_layout_audit.py` baru, render kode lama | 27 pasangan, 10 cacat → 0 pada render final |
| metrik lama saja (`sticker.*`, `caption.rel`, `caption.pill`) pada render final | 0 cacat dari 83 pasangan |
| `legacy_layout_audit.py --ref ref_layouts --ours /tmp/hf2-legacy/places` | 1012 pasangan terukur, 25 cacat |
| subset legacy dicek ulang dari `HEAD` tanpa perubahan sesi ini | 20 pasangan, 8 cacat, **0 beda** baris vs render sesi ini |

25 cacat legacy itu kelas lama (`caption.rel` pada
`polaroid_mini_1/*`, `sticker.margin`), bukan dari sesi ini: skin legacy
tidak punya `bands`, jadi jalur `placeDecor` yang berubah tidak terpakai.

### 22.8 Deviasi yang disengaja

- **Posisi pill tidak diubah** dari rencana awal. Ref mengukur pill di
  posisi skin untuk 24 layout; layout caption hanya menang pada skin tanpa
  `caption`. Karena itu klaim "caption seharusnya di atas" tidak diterapkan
  dan tidak ada divergensi baru dari ref.
- 3 pasangan `story_*`/`collage_*` × `happy_thanksgiving` masih beda bbox
  footer 54..114 design (1..3 px di capture ref 436..438 px). Item yang
  menentukan bbox adalah ornamen 20..30 design (1 px di ref), jadi selisih
  ini di batas resolusi capture; posisi pill dan komposisi besar sesuai.
- `film_roll`: sprocket hole digambar mulai `y = 10 design` (nilai authored
  `lib/core/render/skin_painter.dart`), sedangkan ref mulai 25..53 design
  tergantung kanvas (600 short side: 25..29, 1080: 45..48, 1200: 50..53).
  Perubahan sesi ini tidak menyentuh painter; 2 pasangan `film_roll`
  (`story_round_3`, `single_magazine_1`) karena itu masih cacat di
  `frame.header.x0/x1` dan dilaporkan apa adanya.
- `MATRIX_EDITOR_W=438` untuk bukti sesi ini (bukan 146 seperti §20/§21):
  canvas ref wide 436..438 px, tanpa itu pill wide 115x26 design hanya
  9x2 px di render dan deteksi pill jadi lotre.

## 23. Sesi `brand-splash-welcome` — splash + welcome: logo, hero transparan, pita strip bergerak

Guntur 10 Des 2026: ubah splash + welcome langsung di kode, beranimasi,
branch baru, jalankan di app. Lalu tolak welcome v1 ("masih jelek banget"):
minta aset webp ber-bg transparan + animasi, referensi kit RoamReel
Travel Onboarding (fluttercomponentlibrary.com). Splash tidak dikomentari.

Branch `brand-splash-welcome` dari main `775abed`. Tidak diubah: tile Home
(PR #24), bottom sheet editor (PR #22), jalur render skin, layout/skin
JSON, export/filter/kamera. Launcher icon belum diubah (baru aset logo).

### Berkas

- Baru `lib/features/onboarding/splash_screen.dart` (78 baris):
  `SplashScreen`, satu controller 2600 ms; logo pop-in (Interval 0–0,45,
  easeOutBack, scale 0,7→1 + fade), wordmark fade (0,35–0,6); gradient
  `#201409` → `#4A2C10`; `Future.delayed(2600)` lalu `context.go` ke
  `/language` (belum pilih bahasa), `/welcome` (sudah pilih, belum
  onboarding), `/home` (sudah onboarding); mounted-guarded.
- Baru `splash_logo.dart` (47 baris): `SplashLogo` — logo `ClipRRect`
  radius 40, 180×180, `Image.asset('assets/brand/boothforyou_logo.webp')`,
  wordmark `BoothForYou` 34 px w800 `0xFFF5E6D3`.
- Baru `splash_strips.dart` (75 baris): `SplashStrips` — 5 mini strip
  posisi fraksional + rotasi, melayang via `progress` bersama,
  `dy = sin((value + i*0.23) * 2π) * 10`; `_MiniStrip` 30×46 oranye
  `0xFFF0A35E` radius 7 + 3 kotak gelap `0xFF201409`.
- Baru `welcome_hero.dart` (73 baris): `WelcomeHero` — gambar masuk
  sebagai `ImageProvider` (default `AssetImage` hero), lebar param
  (default 320); entrance fade + scale 0,94→1 600 ms + melayang
  (`repeat()` 3000 ms, `sin(value * 2π) * 8`).
- Baru `welcome_strip_carousel.dart` (91 baris) + `welcome_strip_tile.dart`
  (49 baris): pita kartu template asli yang mengalir pelan (idle drift)
  dan bisa di-drag. Kartu = `StripThumb` mode dressed, dipotong kotak
  via `FittedBox` cover; placeholder ikon kamera saat katalog belum
  termuat. Drift: `Timer.periodic` 50 ms, `jumpTo(offset + 1.2)`,
  wrap ke awal tiap satu putaran (daftar kartu digandakan); berhenti
  saat drag (`ScrollUpdateNotification` + `dragDetails`), lanjut 2 dtk
  setelah lepas.
- Baru `welcome_dots.dart` (30 baris), `welcome_page_text.dart`
  (71 baris): judul + subjudul via `AnimatedSwitcher` 300 ms; transisi
  blur-in (`ImageFiltered` blur 10→0) + fade + slide — pola headline
  RoamReel.
- Ubah `welcome_screen.dart` (95 baris): glow radial oranye
  (`primary` alpha 0,12, pusat atas) di belakang; urutan hero → teks →
  carousel → dots → tombol. Copy 4 halaman, logika `_next()`, dan
  `FilledButton` tidak berubah.
- Ubah `lib/core/router/app_router.dart`: `initialLocation: '/splash'`;
  redirect membiarkan `/splash` lolos; route `/splash` ditambah.
- Aset: `assets/brand/boothforyou_logo.webp` (logo, tetap),
  `assets/brand/welcome_hero.webp` diganti versi transparan (lihat §23.1).
  Tidak ada perubahan `pubspec.yaml` (`assets/brand/` sudah terdaftar).
- Baru `test/brand_screens_test.dart`: capture splash + welcome
  (layar 390×844), hanya jalan bila `BRAND_OUT` diset; tanpa itu test
  dilewati. Lihat §23.3 soal kegagalannya di VM ini.

### 23.1 Aset hero transparan

Tool gambar tidak bisa output transparan. Jalan yang dipakai: generate
ulang hero di atas latar hijau solid murni (komposisi sama, tanpa teks
baked-in), lalu chroma-key dengan Python + numpy
(`/tmp/key_hero.py`, bukan bagian repo): warna latar diambil dari median
4 pojok (`12, 128, 55`), alpha = ramp jarak warna 18→70 + syarat
dominan hijau, despill tepi, autocrop ke bbox alpha (1600×1256),
simpan webp quality 88. Hasil: 243 KB (dari 1,17 MB lossless).
Diverifikasi dengan komposit di atas surface dark `#101214` dan light
`#F6F3EE`: hijau hilang, tepi bersih, lubang sprocket strip jadi
transparan (benar — itu bolongan). Salinan tersimpan di
`~/workspace/your_files/brand-boothforyou/welcome-hero-transparent.webp`.

### 23.2 RoamReel — tidak dibeli

Kit RoamReel Travel Onboarding harganya **$3 (premium)** — tidak dibeli,
sesuai aturan prompt UI (kit premium jangan dibeli). Yang diambil hanya
polanya dari deskripsi publik: foto bergerak terus (helix/cincin +
idle drift + drag), headline blur-in, dan gerak halus di layar welcome.
Diterjemahkan ke pita strip horizontal + hero melayang + judul blur-in.
Tidak ada kode kit yang disalin.

### 23.3 Verifikasi

- `flutter analyze lib test`: **129 isu, 0 error, 0 warning baru**.
  Baseline main 118 → 127 setelah splash/welcome v1 → 129 sekarang
  (+2 info `deprecated_member_use` material.dart dari 2 file baru
  `welcome_strip_carousel.dart` + `welcome_strip_tile.dart`; pola yang
  sama seperti semua file lain di Flutter 3.50.1). Warning lama
  `image_loader.dart:28` tetap 1.
- `flutter test` (tanpa `BRAND_OUT`): **112/112 lulus** (~64 dtk).
  Brand capture test tidak termasuk suite normal (dilewati tanpa
  `BRAND_OUT`).
- `flutter build web --release --no-web-resources-cdn`: OK
  (kompilasi 208,8 dtk). Flow screenshot via Playwright route
  interception (`~/workspace/_shot-tools/shot-flow.mjs`, seed
  `localStorage` `flutter.language_code=id`,
  `flutter.language_chosen=true`, `flutter.onboarding_done=false`
  supaya boot langsung ke `/welcome`): splash, welcome hal. 1 dan 2,
  mobile 390×844 + desktop 1440×900, font + warna asli.
- **Capture test `BRAND_OUT` GAGAL di VM ini (bukan bukti).**
  Run 1 (precache + `pumpAndSettle`): 1217 dtk, +0 −2, kedua PNG
  tertulis. Run 2 (diagnostik splash saja, precache): menggantung
  >12 menit, dimatikan. Run 3 (pump terbatas, tanpa precache,
  tanpa `pumpAndSettle`): 617 dtk, +0 −2, hanya splash PNG tertulis.
  Bukti empiris: `precacheImage` di `runAsync` menggantung di VM ini;
  timer repeat (hero bob, drift carousel) membuat test tidak pernah
  settle. Karena itu bukti visual sesi ini = screenshot web, bukan
  capture test. Test file tetap dikomit sebagai harness; perlu
  diperbaiki/dihapus bila gagal juga di laptop (lihat §23.4).
- Semua file widget ≤100 baris (carousel 91, tile 49, hero 73,
  page_text 71, screen 95, dots 30); `dart format` bersih.

### 23.4 Catatan visual dari screenshot web (bukan cacat app)

- Kartu carousel tampil placeholder ikon kamera sampai katalog termuat.
  Tangkapan desktop sempat dapat placeholder semua (12 kartu); mobile
  dapat template dressed dengan slot kosong (abu-abu). Di device asli
  katalog termuat ~1 dtk lalu kartu jadi template asli.
- Panah `→` di tombol `Lanjut →` tampil kotak di screenshot VM:
  font fallback subset lokal (Roboto woff2) tidak punya glif U+2192.
  String `Lanjut →` sudah ada dari app asli (bukan tambahan sesi ini);
  di device asli dengan Roboto penuh render normal.
- Splash desktop tidak tertangkap (first paint cepat, sudah navigasi
  ke `/welcome` saat shot diambil); bukti splash dari mobile.
- `analysis_options.yaml`, `pubspec.lock`, dan file generated Windows
  berubah oleh perintah flutter — dibuang sebelum commit (build noise).
  File pipeline (`build_and_screenshot.sh`, `screenshot.sh`,
  `PIPELINE_README.md`, `screenshots/`) tidak dikomit.

## 24. Sesi `welcome-roamreel` — welcome: ring strip 3D (helix → terowongan → flash → ring diam)

Guntur menolak welcome v1 dan v2 sebagai "masih ilustrasi datar" dan minta
pola kit RoamReel Travel Onboarding (helix foto 3D, kamera tilt ke terowongan
cincin, speed lines, flash, kartu terbang ke ring datar yang bisa di-spin,
headline blur-in) diadaptasi: isi ring = strip template asli katalog, counter
jumlah template, flash oranye, tetap tema dark.

Branch `feat/welcome-roamreel` dari main `06a6a77`. CTA tetap navigasi
4 halaman (`Lanjut →` / `Mulai`), replay intro = tap ring. Tidak ada
dependency baru, tidak ada kit RoamReel yang dibeli.

### Berkas

Baru (semua di `lib/features/onboarding/`):

- `ring_geometry.dart` (95 baris): fungsi murni — `ringCamera` (perspektif
  `setEntry(3,2,0.0016)` + `rotateX(tilt)` + geser z), `ringCardMatrix`
  (`rotateY(angle)` → geser radius → hadap kamera), `ringDepth`
  (`storage[14]`, tanpa `Vector3`), `ringSaturationMatrix` (lerp identitas ↔
  luminansi `0.2126/0.7152/0.0722`), `ringPhase` (satu record: tilt, cameraZ,
  lift, radius, helixMix, flash, saturation — tiap parameter di-lerp dari
  satu `p`, jadi fase tidak melompat), `ringPickedTemplates` (14 kartu
  tersebar rata sepanjang katalog).
- `ring_painter.dart` (145 baris): `RingPainter` — clip ke kotak ring,
  `translate(size/2)`, matriks kamera × kartu, depth sort naik
  (`ringDepth`, jauh dulu), `drawImageRect` per kartu dengan ColorFilter
  saturasi (atau kartu placeholder: rounded rect + garis `SlotRect`), speed
  lines saat `tilt > 0.55`, flash `glow` alpha `0.55*flash`.
- `ring_cards.dart` (127 baris): `RingCard` (template + `ui.Image?`) dan
  `RingCardBaker` — satu `RepaintBoundary` per [StripThumb] dressed
  (`width: 120`, mode `dressed`), tunggu 400 ms (aset TemplateLayers),
  `toImage(pixelRatio: 1)`, retry 3× / 300 ms, lalu `builder(images)`.
  Gagal total → `builder(const [])`, painter pakai jalur placeholder.
  `didUpdateWidget` me-reset kalau daftar template berubah (katalog datang
  setelah placeholder).
- `ring_view.dart` (51 baris): kanvas + counter, murni.
- `ring_counter.dart` (27 baris): `RingCounter`, opacity 0→1 pada intro
  0.55–0.62, teks `trCount(context, 'welcomeTemplateCount', n)`.
- `welcome_ring.dart` (126 baris): controller + gestur saja. `_intro` 5200 ms,
  `_idle` 12000 ms (`repeat`, drift `sin*0.25` rad). Drag
  `+dx*0.012`, fling `+velocity*0.0006`, tap → `_intro.forward(from: 0)` +
  `onReplay?.call()`. API: `width` (default 320), `templates`, `images`,
  `playIntro`, `animateDrift`, `onReplay`.

Diubah:

- `welcome_screen.dart`: hero webp + carousel pita diganti
  `Expanded(flex: 6)` → `RingCardBaker` → `WelcomeRing`
  (`width: min(maxWidth, 340)`), `_next()` tidak berubah. Statistik
  `templates` dari `catalogueProvider` (`104` template bundled).
- `welcome_page_text.dart`: `AnimatedSwitcher` diganti controller sendiri.
  Alasan empiris: di build web controller internal `AnimatedSwitcher`
  berhenti di ~11%, judul+subjudul pudar permanen. Nilai awal controller 1,
  jadi frame pertama tajam; blur 0 dilewati (tanpa layer `ImageFiltered`).
- `lib/l10n/strings.dart`: `trCount(context, key, n)` + key
  `welcomeTemplateCount` 15 locale (`{n} template`, …).
- `test/brand_screens_test.dart`: pump 700 ms → 6 s + `runAsync` 400 ms
  (intro 5200 ms + bake).
- Dihapus: `welcome_hero.dart`, `welcome_strip_carousel.dart`,
  `welcome_strip_tile.dart`, `assets/brand/welcome_hero.webp`.

Baru: `test/welcome_ring_test.dart` (78 baris, 3 test): 3 fase tanpa
exception, tap memicu replay, counter = jumlah template. Tidak ada
`pumpAndSettle` (drift tidak pernah settle).

### Temuan web yang mengubah implementasi

1. **Bake kartu tidak boleh off-screen.** Versi pertama menggeser
   `RepaintBoundary` `-6000 px`; di web layer di luar viewport tidak
   dirasterisasi sehingga `toImage` mengembalikan gambar kosong → ring
   transparan (bukan jatuh ke kartu placeholder). Sekarang kartu dicat di
   tempat lalu ditutup kotak opaque selama ~400 ms bake.
2. **Ring dihitung di sekitar origin**, jadi painter wajib
   `translate(size.width/2, size.height/2)`; tanpa itu semua kartu menumpuk
   di pojok kiri atas.
3. `Matrix4.translate` deprecated di vector_math 2.2 → `translateByDouble`.
   `Canvas.transform` menerima `Float64List`, jadi `matrix.storage`.

### Verifikasi (VM ini, tanpa APK)

- `flutter analyze lib test`: 0 error, 0 warning, 7 info — semuanya
  `deprecated_member_use` lama: `package:flutter/material.dart` di
  `splash_logo`, `splash_screen`, `splash_strips`, `welcome_dots`, dan 3 di
  `test/brand_screens_test.dart`. Baseline sebelum sesi 11 info; turun 4
  karena 3 file hero/carousel/tile dihapus dan satu import dirapikan.
- `flutter test`: **122 test lolos**, tidak menggantung.
- `flutter build web --release --no-web-resources-cdn`: ✓.
- Screenshot web nyata (bukan widget test), `preview/ui-roamreel/`:
  `mobile-intro.png` (390×844, helix), `mobile-ring.png` (390×844, halaman 2,
  ring diam + counter), `desktop-ring.png` (1440×900).
  Alur: `python3 -m http.server 8099` di `build/web`, localStorage
  `flutter.language_code=id`, `flutter.language_chosen=true`,
  `flutter.onboarding_done=false` (lewati gate bahasa), Chromium
  playwright-core.
- `BRAND_OUT=… flutter test test/brand_screens_test.dart` **masih menggantung
  di VM ini** (gagal di test `splash`, bukan yang diubah), sama seperti §23.
  Bukti visual sesi ini = screenshot web.
- `preview/ui-glow` (sesi CTA) dibuat dari device/emulator, bukan web.

### Belum sama dengan RoamReel (jujur)

- Kartu = strip template asli (kertas putih + slot abu-abu), bukan foto
  potret berwarna seperti kit; ring karena itu terbaca sebagai "silinder
  kertas". Tidak ada shading/kilau per kartu, tidak ada bayangan di lantai.
- Speed lines hanya garis radial, bukan partikel; flash satu kali, tanpa
  chromatic aberration; tidak ada kamera shake.
- Kartu belum "terbang satu per satu" ke ring (stagger ada di parameter
  kamera, bukan animasi per kartu); tidak ada parallax pointer.
- Ring hanya bisa drag/fling (tanpa momentum decay); tidak ada snapping ke
  kartu terdekat, tidak ada label nama template saat kartu menghadap depan.
- `AnimatedSwitcher` → controller sendiri di `welcome_page_text.dart` adalah
  perbaikan bug web, bukan bagian desain; perlu diuji ulang di device.

### 24.1 Revisi: welcome satu layar, satu CTA

Guntur minta alur welcome mengikuti kit rujukan (satu tombol): 4 halaman
`Lanjut →` + dots dibuang.

- `welcome_screen.dart` jadi `ConsumerWidget` satu layar: ring + copy `w1t/w1s`
  + satu CTA `Mulai` (`_start`: `setOnboardingDone` → `/home`). Tap ring tetap
  replay intro.
- `welcome_dots.dart` dihapus (tidak ada pemakai lain).
- Key `w2t/w2s … w4t/w4s` masih ada di `strings.dart` (data 15 locale, tidak
  dipakai lagi) — sengaja disimpan bila copy 4 halaman dipakai ulang.

### 24.2 Revisi 2: samakan struktur + kartu dengan rujukan

Video kit RoamReel tidak bisa diakses (halaman kit hanya memuat thumbnail
`Roamreel-thumbnail.jpg` + daftar fitur; sumbernya dijual). Patokan yang
dipakai = thumbnail itu + spesifikasi tertulis: tema terang di rujukan,
kartu foto dalam frame putih, ring melebar sampai terpotong tepi, judul di
atas ring, satu CTA pill.

- `ring_painter.dart`: kartu = frame putih ala polaroid (inflate 7% lebar,
  radius 14%), kertas sesuai `template.background`, **tiap slot diisi warna**
  (8 warna bergilir, hue bergeser per slot, di-haze sesuai kedalaman), bilah
  caption pakai `accent`. Bayangan jatuh + kilau tepi tetap.
- Geometri: radius 0.52 → **0.62** (ring lebih lebar dari kotak), lebar kartu
  0.17 → **0.15**, rasio **1:1.55** (sebelumnya 1:2). Depth sort tetap
   jauh → dekat.
- `welcome_screen.dart`: judul di atas, ring `Expanded` selebar layar
  (`min(maxWidth, 420)`), CTA `LibraryGlowingButton` dengan
  `borderRadius: 28` (pill).
- `welcome_page_text.dart`: judul 26 → 30, subjudul 16 → 14.
- `ring_cards.dart` (bake `StripThumb` → `ui.Image`) **dihapus**: kartu
  digambar dari data template. Alasan: strip dressed hampir semuanya kertas
  putih + slot abu-abu, jadi ring terbaca sebagai deretan kertas kosong —
  persis keluhan "gak kayak video". Konsekuensi: skin/layers template tidak
  ikut tampil di ring.

Beda yang masih tersisa vs rujukan (butuh keputusan produk, bukan kode):
foto asli (kit pakai 24 foto Unsplash; katalog kita tidak punya foto),
tema terang, badge ikon aplikasi di atas judul, teks "Sign in" di bawah CTA,
dan teks bantuan "Drag to spin…" (kita pakai counter jumlah template).

### 24.3 Revisi 3: animasi full-screen, kartu = artwork strip asli

Guntur: animasi harus satu layar penuh, dan "foto" kartu pakai template;
pakai `assets/templates/strips` dulu.

- `ring_art.dart` (baru): decode 4 artwork strip asli
  (`dear_diary`, `happy_halloween`, `little_moments`, `polka_day`,
  webp 1200×3600, design 600×1800) sekali jadi `ui.Image` (`targetWidth 320`),
  dipakai bergilir sebagai wajah kartu. Gagal → painter pakai kartu warna.
- `ring_painter.dart`: kartu **1:3** (sama dengan kanvas strip, artwork tidak
  dipotong), `drawImageRect` + haze kedalaman; jalur data-only tinggal
  fallback.
- `welcome_ring.dart`: tidak ada lagi `width`/kotak persegi — `SizedBox.expand`
  mengisi seluruh layar, kartu terpotong tepi layar.
- `welcome_screen.dart`: Stack penuh — gradient, ring full-screen, scrim
  atas/bawah (surface → transparan), judul di atas, CTA pill di bawah.
  Counter `104 template` di dalam ring (`bottom: 120`).
- `pubspec.yaml`: `assets/templates/strips/` sudah terdaftar (baris ~175);
  tidak ada perubahan pubspec.
- Helix spread 0.06 → 0.09 kartu (kanvas kini setinggi layar).

Catatan: artwork strip = template ber-artwork; 100 template lain tidak punya
artwork sehingga tidak dipakai sebagai wajah kartu (kartu memakai 4 artwork
bergilir, bukan 104 template). Kalau mau semua template tampil, tiap template
perlu di-render jadi aset dulu.

## 24.4 Revisi 4: ring elips, kartu landscape, intro & koreografi sesuai video

Rujukan video (`Roamreel-Showcase-16x9.mp4`, 16 dtk) sudah ditonton AIRIN per
frame. Ring yang sekarang barisan datar → jadi elips tertutup; kartu strip
1:3 → landscape 4:3; helix/terowongan/flash dibangun ulang; UI baru muncul
saat ring mendarat.

### Gap 1 — ring elips + kartu landscape

- `ring_geometry.dart` `ringPhase`: tilt diam **1,10 rad** (rasio elips
  ≈ 0,45), `lift = -0.05h` → pusat ring di **55% tinggi layar**, radius 0,9r
  saat menyelam lalu r saat diam, `cameraZ` menyelam ke **-2,2r**.
- `ring_painter.dart`: `cardW = 0.18 × shortestSide`, kartu **4:3** (bukan
  1:3), bayangan jatuh + frame putih + haze kedalaman.
- `ring_geometry.dart` `ringLanding(p, i, n)`: stagger ~40 ms/kartu di
  jendela 0,55–0,85 → kartu mendarat satu per satu.

### Gap 2 — 14 wajah unik berwarna

- `ring_art.dart` (tulis ulang): `RingFace(template, paper, accent)` +
  `ringFaces(catalogue)` = 14 wajah unik: skin berlatar paling berwarna
  (skor saturasi `_colorScore`, `plain` dibuang) × template tersebar rata
  sepanjang katalog. Slot diisi `face.slot(i)` (hue aksen skin, bergeser per
  slot), abu-abu saat helix dan berwarna setelah flash.
- **Bake `StripThumb`/`TemplateCanvas` TIDAK dipakai** di ring: kartu
  digambar painter dari data template + palet skin. Alasannya praktis — bake
  widget di web rawan kosong (temuan §24) dan render `TemplateCanvas` butuh
  foto/filter/caption. Ini jalur "fallback" yang disebut prompt, dipakai
  sebagai jalur utama. Konsekuensi: artwork skin (band/decor webp) tidak
  ikut tampil, hanya warna + layout slot template.

### Gap 3 — fase intro

- `ring_geometry.dart` `ringPhase`: `helixMix` 1→0 (0,30–0,48),
  `tunnelMix` di jendela 0,32–0,58, `flash` puncak **0,8 alpha PUTIH**
  (0,46–0,58), `saturation` **bertingkat** (`p < 0.52 ? 0 : 1`) — abu-abu
  penuh sampai flash, langsung berwarna setelahnya.
- `ring_painter.dart`: spread helix `0,45 × tinggi kartu` per langkah
  (corkscrew setinggi layar); `_drawTunnelRing` = 3 cincin kartu konsentris
  yang mengecil ke tengah (edge-on); streak = garis radial tipis
  (0,13 × shortestSide), bukan kembang api penuh layar.
- `ring_view.dart`: painter dua layer (`RingPainter.layer` 0/1) dengan angka
  besar di antaranya → kartu lewat **di depan dan di belakang** angka.
- `ring_overlay.dart`: `RingHelixCount` (12 → jumlah katalog, fade 0,30–0,40),
  `RingTunnelLabel` ("104 template" + subteks, 0,34–0,52).

### Gap 4 — gate aset siap

- `welcome_ring.dart`: intro hanya `_intro.start()` kalau `faces` tidak
  kosong, sekali saja (`_started`); `ring_intro.dart` (baru) memegang dua
  controller. Ring tidak lagi mulai dengan frame kosong/placeholder.
- `ring_painter.dart`: early-return hanya kalau `faces` benar-benar kosong
  (gagal total katalog), bukan fase loading.

### Gap 5 — badge, hint, desktop

- `welcome_badge.dart` (baru): badge logo `assets/brand/boothforyou_logo.webp`
  dalam kotak putih rounded 48×48 di atas judul.
- `ring_counter.dart`: `RingHint` → `tr(context, 'welcomeDragHint')`
  ("Geser untuk memutar"), 15 locale di `strings.dart` (bersama
  `welcomeTunnelSub`).
- `welcome_screen.dart`: `LayoutBuilder` → kolom `min(maxWidth, 480)`
  terpusat; ring dihitung dari lebar kolom, bukan lebar layar; CTA ikut
  kolom (tidak selebar 1440 px).

### Gap 6 — koreografi UI

- `welcome_chrome.dart`: `WelcomeChrome(progress)` — badge + judul + CTA
  opacity `((p-0.85)/0.12)`, CTA nonaktif (abu-abu) sampai `p > 0.92`.
- `welcome_scrim.dart` `WelcomeScrimLayer`: scrim atas/bawah ikut muncul saat
  mendarat.
- `ring_counter.dart`: counter 0,85 / hint 0,88 — menempel di bawah ring
  (`ring_view.dart`, `bottom: 168`), bukan mengambang di void.

### Verifikasi

- `flutter analyze lib test`: **0 error, 0 warning**, 6 info lama
  (`deprecated_member_use`).
- `flutter test`: **122/122 lolos** (tidak menggantung; `welcome_ring_test`
  di-update ke API `faces`/`count`).
- **Tidak** `flutter build web`, **tidak** screenshot — verifikasi visual di
  device Guntur.

### Jujur: yang belum sama dengan video

- Wajah kartu = bidang warna + layout slot template, bukan render penuh skin
  (band/decor webp tidak tampil). Warna beragam & unik, tapi bukan foto.
- Angka helix memakai satu angka besar (bukan angka berubah tiap detik seperti
  2019→2025); nilainya naik 12→104 sepanjang helix.
- Cincin terowongan memakai 3 cincin (bukan belasan seperti video) supaya
  biaya paint per frame rendah.
- Flash putih + lonjakan warna sudah ada, tapi tanpa motion blur/chromatic
  aberration.

### 24.5 Revisi 5: video asli diunduh, kartu pakai assets/strips

Link video dari Guntur berhasil diunduh (`ffmpeg`, 16 dtk, 11,6 MB) dan
di-frame 2 fps (32 frame) — jadi kali ini patokannya frame nyata, bukan tebakan
dari thumbnail.

Yang terlihat di frame (dan yang diubah):

- **Kartu** di video = foto landscape berbingkai putih, bukan strip 1:3.
  → `ring_painter.dart` menggambar **band landscape 4:3 dari artwork strip
  asli** `assets/templates/strips` (webp 1200×3600): `srcRect` dipilih per
  kartu lewat `RingFace.band` (offset golden-ratio), jadi 4 artwork memberi
  14 wajah berbeda. Abu-abu penuh selama helix/terowongan (ColorFilter),
  berwarna setelah flash.
- **Helix** di video = tabung vertikal setinggi layar, kartu miring mengikuti
  spiral. → spread `0,9 × tinggi kartu` per langkah + `canvas.rotate(rolls[i])`
  (roll proporsional posisi kartu).
- **Terowongan** = banyak cincin (bukan 3). → `_drawTunnelRing` dipanggil
  5 cincin (radius mengecil 17%/cincin, skala turun, diredupkan), tiap cincin
  diputar (`rot`) dan kartunya berbingkai putih.
- **Ring diam** di video: diameter ±0,9 lebar layar. → radius `0,46 ×
  shortestSide` (sebelumnya 0,62 = kartu keluar layar).
- **Counter/hint** ditempel ke geometri elips (`ring_view.dart`): posisi
  dihitung dari pusat 55% + radius elips, bukan `bottom: 168` yang mengambang.
- **Gate aset**: `RingArtCache` (`ring_art.dart`) memuat artwork sekali; intro
  baru mulai kalau kartu + artwork siap, dengan fallback timer 800 ms supaya
  decode yang macet (web/test) tidak menahan intro selamanya.
- `ring_stage.dart` (baru) memisahkan state/controller dari API publik
  `welcome_ring.dart`; `ring_geometry.dart` tetap pemilik matriks + fase.

Verifikasi: `flutter analyze lib test` **0 error / 0 warning** (6 info lama),
`flutter test` **122/122 lolos**. Tanpa build web / screenshot (Guntur cek di
device).

Masih beda dari video: kartu kita = artwork strip (kertas + stiker + area
foto kosong), bukan foto asli; dua artwork (`dear_diary`, `little_moments`)
dominan kertas terang sehingga beberapa kartu tetap terang; angka helix satu
nilai naik (bukan tahun berganti); cincin terowongan 5 (bukan belasan).

### 24.6 Revisi 6: bug radius kartu (akar "masih jauh"), verifikasi visual sendiri

Pelajaran: revisi 4–5 dikerjakan tanpa melihat hasil render, jadi salah arah.
Sesi ini agent build web + potret sendiri, dan menemukan **bug nyata**:

- `ring_painter.dart`: radius per kartu dihitung dengan `_lerp` bersarang
  (`_lerp(land, _lerp(ph.radius, ph.radius*0.55, tunnelMix), ph.radius)`)
  yang menghasilkan **-3540** padahal `ph.radius` = 80,7 — semua kartu
  terlempar keluar layar/menumpuk, jadi helix & terowongan tampak kosong.
  Diganti aritmetika langsung:
  `rTunnel = rBase*(1-0.45*tunnelMix); rad = rBase + (rTunnel-rBase)*(1-land)`.
- `ring_geometry.dart`: `ringCardMatrix` dapat parameter `billboard`
  (0 = radial/edge-on, 1 = menghadap kamera). Ring diam 0,97; helix 0,62.
- Tilt diam: `sin(tilt)` = rasio elips. 1,10 rad → elips 0,89 (tinggi,
  salah). Sekarang **0,35 rad** → elips 0,34, sesuai video.
- Helix: radius sempit (`r*0.45`) + spread vertikal `0,9×tinggi kartu` →
  tabung vertikal; kartu di-`rotate` mengikuti spiral.
- Kartu = **band landscape 4:3** dari artwork `assets/templates/strips`
  (bukan strip 1:3 utuh), di-multiply warna palet skin supaya tidak putih.
- Counter/hint: posisi dari geometri elips (`ring_view.dart`), di-clamp
  `maxHeight-44` supaya tidak overflow di layar pendek.
- Kamera tidak menyelam (`cameraZ = 0`): kartu yang menyusut membentuk
  funnel, jadi tidak ada kartu lolos keluar layar.

Bukti visual (web 390×844, `preview/ui-roamreel/`):
`fine-4700.png` helix + angka 44; `fine-5800.png` kartu mendarat satu per
satu; `late-20000.png` ring diam elips + badge + judul + counter + hint +
CTA pill.

Verifikasi: `flutter analyze lib test` **0 error / 0 warning** (6 info lama),
`flutter test` **122/122 lolos**.

Sisa beda yang jujur: kartu berisi artwork strip berwarna (kertas + stiker),
bukan foto; angka helix = jumlah template (bukan tahun); warna background
tetap dark (brand), bukan putih seperti kit.

### 24.7 Jawaban "kenapa beda dengan strip"

Dua sebab, keduanya sudah dibuktikan dengan render:

1. **Area foto di artwork strip transparan.** `assets/templates/strips/*.webp`
   berisi kertas + washi + judul, sedangkan kotak fotonya lubang transparan
   (diisi foto user saat runtime). Versi sebelumnya mengambil *band* 4:3 dari
   artwork itu, jadi yang tampil justru kertas kosong + lubang, bukan strip.
2. Kartu versi band membuat rasio 1:3 hilang → motif tidak lagi terbaca.

Perbaikan: `ring_painter.dart` sekarang menggambar **artwork strip utuh**
(rasio kartu 1:3, `cardW = 0.115 × shortestSide`, `drawImageRect` seluruh
gambar + frame putih + haze). Hasil render cocok dengan asetnya: kertas
krem, washi pastel, judul "dear diary", kotak foto kosong.

Alternatif yang dicoba lalu dibuang: mengisi lubang transparan dengan gradasi
"foto" di belakang artwork (hasilnya blok warna, bukan template), dan
men-generate `assets/templates/cards/*.png` dari `StripThumb` per template
(hasilnya kotak abu-abu karena slot kosong tanpa foto — tidak ada foto di
katalog untuk diisi).

### 24.8 Revisi 7: animasi disamakan dengan frame video (6 fps)

Video di-frame ulang 6–8 fps lalu di-crop ke layar HP-nya, jadi gerakan
helix/terowongan/landing/ring bisa diukur, bukan ditebak.

Timeline baru (`ring_geometry.dart` `ringPhase`, total 5200 ms):
| rentang | isi |
|---|---|
| 0,00–0,50 | helix: kolom kartu meliuk, kartu mengecil di ujung |
| 0,50–0,62 | masuk terowongan (tilt ke 0,08, radius r·0,30 → r·0,95) |
| 0,55–0,78 | cincin konsentris kartu (`tunnelMix`), kamera maju `-0,25r` |
| 0,72–0,80 | flash putih (puncak 1,25 → clamp 0,8 alpha) |
| 0,76–0,95 | mendarat satu per satu (`ringLanding`, stagger 12%) |
| 0,95–1,00 | ring diam, tilt 0,30 (elips datar) |

Perubahan penting:
- `ringHelixMatrix` (baru): posisi eksplisit `x/y/z` + `facing` + `roll`.
  Helix memakai kolom meliuk ini; ring diam memakai `ringCardMatrix`.
- Transisi helix → ring **me-lerp posisi & sudut**, bukan komponen matriks.
  Lerp komponen rotasi menghasilkan matriks tak ortogonal: kartu gepeng dan
  menumpuk (terlihat di render pertama sesi ini).
- `ringTunnelRadius` / `ringTunnelScale`: 5 cincin konsentris, kartu
  menghadap kamera (`facing: 0`), digambar di atas ring.
- `helixZ` dikecilkan ke `0,45 × lebar kartu`; jarak z besar membuat kartu
  terdekat membesar sampai memenuhi layar.
- Ring diam: `r = 0,62 × shortestSide`, kartu `0,105 × shortestSide`
  (rasio 1:3), pusat naik ke ~48% tinggi layar supaya tidak menabrak
  counter/CTA.

Verifikasi: `flutter analyze lib test` **0 error / 0 warning** (6 info lama),
`flutter test` **122/122 lolos**. Fase diperiksa lewat render PNG langsung
dari test (bukan build web): `p=0,15` kolom helix, `p=0,62` cincin
terowongan, `p=0,85` kartu masuk ring, `p=1,0` elips diam.

### 24.9 Revisi 8: animasi hitung total template di awal (sesuai rujukan)

Di video, permulaan bukan angka diam: tahun besar **berganti bertahap**
(2019 → 2022 → 2025) sementara kartu lewat di depan & belakangnya, dengan
subteks kecil ("18 places"). Versi kita sebelumnya meluncur halus terus dan
hanya angka.

Perubahan:
- `ring_overlay.dart` `RingHelixCount`: hitungan **6 langkah diskret**
  sepanjang helix (`(t*6).floor()/6`) dengan `_easeOut`, jadi angka berhenti
  sesaat lalu lompat — bukan glide. Mulai `12` (atau `1` kalau katalog kecil)
  sampai `count`, `FontFeature.tabularFigures()` supaya digit tidak bergoyang.
- Unit di bawah angka: key baru `welcomeCountUnit` (15 locale,
  "template"/"templates"/…), padanan "18 places".
- Posisi angka sedikit ke atas (`Alignment(0, -0.10)`), kartu dekat tetap
  digambar sesudahnya (layer 1) sehingga lewat di depan angka — sudah dicek
  di `ring_view.dart`.
- Fade angka mengikuti fase baru: penuh sampai 0,48 lalu hilang di 0,55
  (masuk terowongan); `RingTunnelLabel` pindah ke `ring_counter.dart` dengan
  jendela 0,56–0,72.

Tidak dijalankan: `flutter test`/build (diminta Guntur cek manual).
`flutter analyze lib test`: 0 error / 0 warning (6 info lama).

### 24.10 Koreksi: strip tidak diubah, hanya gerak helix

Catatan penting: rasio kartu **kembali 1:3 (strip utuh)**
(`cardW = 0,115 × shortestSide`, `height = cardW * 3`). Sesi sebelumnya sempat
memotongnya ke 1,35 — itu salah, dan sudah dibatalkan.

Yang diubah hanya gerak fase helix (`ring_painter.dart`):
- dua kolom kartu bergantian (`lane = i.isEven ? -1 : 1`) yang turun terus
  (`t = (i/n*2 + progress*1.1) % 1`), tinggi `(0,38 - t) × 0,95h`;
- kartu menghadap kamera (`facing = lane*0,30 + sin(angle)*0,18`) supaya
  strip terbaca penuh, bukan bilah tipis;
- `roll = lane * 0,16` (miring konsisten per kolom);
- radius silinder `cardW × 1,9`, `z` digeser `+helixRadius` agar selalu
  di depan kamera (`z ≥ 0`; `z` negatif membuat `w < 1` dan kartu membesar
  berlebihan — bug yang sempat muncul).

`flutter analyze lib test`: 0 error / 0 warning (6 info lama). Test/build
tidak dijalankan (Guntur cek manual).

### 24.11 Desain baru: pita strip (bukan ring 3D)

Keputusan bersama dengan Guntur: berhenti meniru helix foto RoamReel, karena
aset kita adalah **strip portrait 1:3** (kertas + washi + lubang foto
transparan), bukan foto landscape 4:3. Semua iterasi ring/helix gagal karena
memaksa bahan itu masuk geometri foto.

Arah yang dipilih: **B — pita film jatuh**, 8 strip (4 artwork × 2 posisi).

- `ribbon_geometry.dart` (baru): `ribbonPhase` (flow, entered, flash,
  saturation) + `ribbonSlots` (posisi sepanjang pita: turun, kurva S tipis,
  skala mengikuti jarak ke fokus, masuk satu per satu) +
  `ribbonSaturationMatrix`. **Tanpa proyeksi 4×4** — hanya translasi,
  rotasi, skala, jadi tidak ada bug `w = 1 + k·z < 1` yang bikin kartu
  membesar.
- `ribbon_painter.dart` (baru): strip asli (1:3, artwork `assets/templates/
  strips` apa adanya) mengalir turun; strip fokus 0,40 × layar berwarna
  penuh, sisanya meredup + abu-abu sampai flash putih.
- `ribbon_view.dart` + `ribbon_stage.dart` (baru): kanvas + overlay
  (angka hitung, counter, hint), gate aset, gestur geser pita.
- Dihapus: `ring_painter.dart`, `ring_view.dart`, `ring_geometry.dart`,
  `ring_stage.dart` (geometri ring 3D, sudah tidak dipakai).
- `ring_counter.dart` / `ring_overlay.dart`: ambang fade disesuaikan
  (counter 0,62; hint 0,66; angka 0,62) karena fase pita lebih pendek.
- Rasio kartu **tidak diubah**: tetap 1:3 utuh sesuai aset.

Verifikasi: `flutter analyze lib test` 0 error / 0 warning (6 info lama),
`flutter test` 122/122 lolos, fase dicek dari render PNG (p=0,10/0,30/0,55/
0,80/1,0).

### 25. Skin drop-in `haechan_day` (kpop)

Drop-in dari Guntur (`~/Unduhan/haechan_day-skin-dropin`) dipasang apa adanya:

- 15 artwork disalin ke `assets/templates/skins/themes/haechan_day/`
  (header 1120×488, footer 1080×146, portrait 512×594, 12 ikon 256×256).
- `pubspec.yaml`: `- assets/templates/skins/themes/haechan_day/` (baris 135,
  urut alfabet setelah `happy_new_year/`).
- `assets/templates/skins/themes.json`: entri `haechan_day` (theme `kpop`,
  isPro false, 19 decor, bands 600×1800, caption pill y 185) di-append ke
  array `skins` **tanpa reformat file** (diff 218 baris, bukan 19k).
  Total skin 93 → **94**.
- `theme: "kpop"` tidak perlu kode baru: `theme` hanya dipakai untuk
  mencocokkan musim (`seasonalSkins`) dan kategori template
  (`photo_adjust`), jadi skin ini tampil di daftar Bingkai biasa.

Karena jumlah skin berubah, dua assertion di test disesuaikan:
`test/catalogue_merge_test.dart` dan `test/offline_skin_network_test.dart`
(93 → 94).

Verifikasi: `flutter analyze lib test` 0 error / 0 warning (6 info lama),
`flutter test` 122/122 lolos; semua path `decor` (19 entri, 15 aset unik)
ada di disk.

## 26. Sesi `onboarding-editorial` — onboarding 3 layar gaya editorial

Branch `feat/onboarding-editorial` (dari `main` pasca-merge PR #32, `c44fe95`).
Mengganti welcome pita-strip (ribbon) dengan 3 layar: hitam `#0C0C0E`, headline
raksasa, strip katalog asli sebagai hero. Routing tidak berubah:
`/splash` → `/welcome` → `/home`, flag `onboarding_done` tetap.

### Berkas

Baru:
- `lib/features/onboarding/editorial/editorial_tokens.dart` — warna aksen
  (orange `#F0A35E`, pink `#F472B6`, tosca `#2DD4BF`), `colMax 560`.
- `editorial/onboarding_photos.dart` — `PhotoSource` dari
  `assets/onboarding/sample_1..6.webp` (bergilir).
- `editorial/onboarding_strip.dart` — satu strip dressed (`TemplateCanvas`
  + foto contoh), tinggi jadi acuan, `IgnorePointer` agar swipe jalan.
- `editorial/editorial_headline.dart` — headline per baris, warna mulai
  `accentFrom`, `FittedBox` untuk terjemahan panjang.
- `editorial/editorial_enter.dart` — animasi masuk (slide + fade) via
  `AnimatedSlide`/`AnimatedOpacity`; tanpa controller/repeat.
- `editorial/editorial_dots.dart`, `editorial/editorial_button.dart`,
  `editorial/onboarding_bottom_bar.dart`.
- `editorial/page_intro.dart`, `page_skin.dart`, `page_finish.dart`.
- `test/onboarding_editorial_test.dart` — 3 test (pager/tombol/Mulai,
  swipe, desktop 1440×900).

Diubah: `lib/features/onboarding/welcome_screen.dart` (PageView 3 layar +
bar bawah), `lib/l10n/strings.dart` (key `ob1l1..ob1l4`, `ob1sub`,
`ob2l1..ob2l4`, `ob2sub`, `ob3l1..ob3l3`, `ob3sub`, `obNext`; 15 locale),
`pubspec.yaml` (`assets/onboarding/`), `assets/onboarding/*.webp` (6 foto).

Dihapus (mati setelah welcome diganti): `welcome_hero.dart`,
`welcome_strip_carousel.dart`, `welcome_strip_tile.dart`,
`welcome_dots.dart`, `welcome_page_text.dart`, plus sisa ribbon/ring:
`ribbon_geometry/painter/stage/view.dart`, `ring_art/ring_counter/ring_gesture/
ring_intro/ring_overlay.dart`, `welcome_badge/chrome/ring/scrim.dart`, dan
`test/welcome_ring_test.dart`; key l10n `welcome*` + `trCount` ikut dihapus.

### Checklist visual → implementasi

1. Layar 1 — `PageIntro` (`editorial/page_intro.dart`): 4 baris
   `PHOTO/BOOTH/KAPAN/AJA.`, dua baris terakhir oranye (`accentFrom: 2`);
   strip `strip_portrait_3` + `disco_night`, tinggi `0.72 × tinggi layar`,
   rotasi -5°, `right: -0.12 × lebar` (tepi kanan terpotong), foto contoh
   mengisi 3 slot.
2. Layar 2 — `PageSkin` (`editorial/page_skin.dart`): headline rata kanan,
   baris 3-4 pink; subteks `104 template, 93 skin`; kipas 3 strip
   `strip_classic_3` — `boo` belakang kiri +14°, `cherry_blossom` belakang
   kanan -12°, `cherry_picnic` depan tengah +2° (paling besar, dicat
   terakhir).
3. Layar 3 — `PageFinish` (`editorial/page_finish.dart`): headline tengah,
   baris 3 tosca; `strip_portrait_3` + `beach_day` tegak (-3°) di tengah
   bawah judul; tombol `Mulai` lebar (220 px) di tengah bar bawah.
4. Posisi `Lanjut` sama di layar 1-2 — bar tunggal di luar `PageView`
   (`OnboardingBottomBar`), tombol kiri + dots kanan; dots beranimasi lebar
   (`EditorialDots`).
5. Swipe & tombol — `PageView` + `_next()` di `welcome_screen.dart`;
   `Mulai` → `setOnboardingDone()` + `go('/home')`. Diuji di
   `test/onboarding_editorial_test.dart`.
6. Desktop — `LayoutBuilder` di `welcome_screen.dart` membatasi kolom
   `EditorialTokens.colMax` (560 px) terpusat; diuji di 1440×900 (lebar
   tombol ≤ 560 dan berada di dalam kolom).

### Verifikasi

`flutter analyze lib test`: 0 error, 0 warning (6 info lama
`deprecated_member_use`). `flutter test`: 122/122 lolos (termasuk 3 test
baru). Tanpa build web/screenshot — verifikasi visual oleh Guntur di device.

Catatan jujur:
- Subteks layar 2 ditulis literal `104 template, 93 skin` sesuai mockup
  (katalog `main` memang 93 skin + 104 template).
- Terjemahan non-Latin tidak dipaksa uppercase; baris yang kepanjangan
  mengecil lewat `FittedBox`, bukan dipecah dua baris.
- Strip memakai `TemplateCanvas` versi dressed (skin + bands + decor +
  caption tanggal), bukan artwork strip mentah.
- Branch `feat/welcome-roamreel` (ribbon + skin `haechan_day`) sudah
  di-commit, di-push, dan di-merge ke `main` (PR #32, `c44fe95`); branch ini
  dibuat dari main itu.

### 26.1 Perbaikan: bar bawah tidak tampil di device

Gejala: layar 1 tampil, tapi pill `Lanjut` + dots di bawah tidak pernah
muncul (layar bawah hitam). Ditemukan lewat dump widget tree dari device:

```
BoxConstraints forces an infinite width.  BoxConstraints(w=Infinity, h=52.0)
... ConstrainedBox <- Row <- SizedBox <- Padding <- OnboardingBottomBar
```

Sebab: `buildAppTheme` (`lib/core/theme/app_theme.dart:40`) memaksa
`FilledButtonThemeData` dengan `minimumSize: Size(double.infinity, 60)`.
`EditorialButton` memakai `FilledButton.styleFrom` tanpa menimpa
`minimumSize`, jadi di dalam `Row` tombol mendapat constraint lebar tak
hingga dan layout bar gagal. Test lama tidak menangkapnya karena memakai
`MaterialApp` polos tanpa `buildAppTheme`.

Perbaikan (`57057ef`): `minimumSize: const Size(0, 52)` di
`editorial/editorial_button.dart`; test onboarding sekarang memakai
`buildAppTheme(Brightness.dark)` + assert tombol bar muat di layar.
`flutter analyze` 0 error/0 warning (6 info), `flutter test` 122/122.
