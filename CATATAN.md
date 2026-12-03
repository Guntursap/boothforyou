# CATATAN — paritas skin tanpa header/footer di 4 tempat tampil

Branch: `skin-no-header-footer` (dibuat dari `offline-skins` @ `6cfca97`).
`offline-skins` **belum** di-merge ke `main` (`main` tetap `a784d7f`), jadi
pekerjaan ini menumpuk di atas kerja skin offline dan belum menyentuh `main`.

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
