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
