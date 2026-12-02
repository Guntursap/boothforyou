# Plan: satu geometri slot untuk semua skin

Status: **SUPERSEDED** oleh `docs/SKIN_DRESSING_PARITY_PLAN.md` — gate 0.5 gagal
(app original memang menggeser kotak foto untuk skin `bands`), jadi menyamakan
geometri dibatalkan. Isi di bawah disimpan sebagai bukti pengukuran.

Status asli: dieksekusi sampai Fase 0; BERHENTI di gate 0.5. Bukti menunjukkan
app original menggeser kotak foto pada skin header/footer sebesar 66-611
design (0 dari 51 slot ≤ 5 design), jadi hipotesis plan salah dan Fase 1-4
tidak dijalankan. Lihat `ref_skin_geometry/result.md`.

## Tujuan

Kotak foto (`SlotRect`) identik untuk semua skin: `layout.slots` dipakai
mentah oleh plain, normal (tanpa `bands`), dan header/footer (`bands`). Skin
hanya mengubah dressing (background, pattern, plate, band, decor, caption).
Skin `plain` tidak berubah satu piksel pun. Band skin themed tetap tebal dan
digambar **di luar** kotak foto, jadi isi/crop foto tidak bergeser.

Urutan kerja wajib: bukti di app original dulu (Fase 0), lalu kode (Fase 1-2),
lalu data (Fase 3), lalu verifikasi (Fase 4). Setelah setiap fase, tree harus
build dan `flutter analyze lib test` bersih.

## Kondisi awal (fakta terverifikasi sesi ini)

- `lib/widgets/canvas/slot_geometry.dart:39-45` — satu-satunya pemilih:
  `isThemed => skin.raw['bands'] is Map`; `themed != null &&
  themed.length == layout.slots.length` → `themeSlots`, else `layout.slots`.
- Pemakai resolver: `lib/widgets/canvas/template_canvas_view.dart:70`
  (satu-satunya instansiasi) — melayani editor, picker preview
  (`picker_preview.dart`), project preview (`project_preview.dart`), preview
  harness, skin thumb. Export (`editor_export.dart:53` → `StripExporter.capture`
  atas `RepaintBoundary` yang membungkus `TemplateCanvas`) tidak punya
  geometri sendiri, jadi otomatis ikut.
- Konsumen yang **mem-bypass** resolver: `lib/widgets/strip_thumb.dart:85` dan
  `:145` (kedua painter menggambar `template.slots`); `editor_page.dart:209`
  (`_cropSelected` memakai `layout.slots[i]` untuk aspect crop).
- `lib/widgets/canvas/slot_style.dart:147` — `plain = win == null &&
  chrome == null`; `themed` = `bands` ada; band = `(win.width + rimWidth) *
  slotShort * 1.25 + 1`; radius jawaban `geometry.toSlotRect().displayRadius`.
  Cabang `chrome != null && !themed` (`:198-214`) hanya bisa kena skin dengan
  key `slot` tapi tanpa `bands` — data sekarang tidak punya (satu-satunya
  `slot`: `happy_thanksgiving`, dan dia `bands`).
- `lib/widgets/canvas/slot_tile.dart` — band digambar oleh `_SlotBandPainter`
  di dalam `Positioned.fill` berukuran `geometry.w/h`; isi foto di-clip
  `radius - band`. Band 12 design pada slot 350 memang menyempitkan isi.
- Data: `assets/templates/templates.json` 104 layout, 388 slot; `themeSlots`
  **bukan** turunan `slots`: median selisih (dx, dy, dw, dh) = (+17.6, +59.5,
  −40.2, −139.2) design; 94% slot bergeser y >20, 99.5% berubah tinggi >20;
  hanya 3.4% menjaga x.
- `tools/canvas_bbox.py:582-583` — cermin Python pemilih (dipakai
  `tools/parity_audit.py:84` dan `plain_audit.py` lewat `mapped_slots`).
- `tools/migrate_plain.py:37-71` — generator `themeSlots` satu-shot; tidak
  punya input relevan setelah renderer berhenti membaca `themeSlots` (Fase 2).
- Tidak ada test Dart yang menyentuh `SlotGeometryResolver`, `SlotStyle`, atau
  `themeSlots` (dicek `rg -ln "SlotStyle|SlotGeometryResolver|themeSlots"
  test/` → kosong).
- Harness: `flutter test` headless; capture pixel butuh device lewat
  `tools/preview.sh` (`PREVIEW_DEVICE`, default `3810b0e`, WayDroid
  `192.168.240.112:5555`). Hanya `test/preview_screen_test.dart:31-35` mem-pin
  `polaroid_1` + `happy_thanksgiving`.

## Approach

### Fase 0 — bukti dari app original (gembok keputusan)

Tujuan: membuktikan apakah app original memakai rect slot yang sama saat skin
header/footer dipakai. Hasil fase ini menentukan isi Fase 1; jangan menebak.

0.1 Nyalakan target capture: `waydroid session start` lalu
    `waydroid status` (session RUNNING) atau AVD
    `~/Android/Sdk/emulator/emulator -avd <nama>`. `adb devices` harus
    menampilkan satu device. Set device:
    `export PREVIEW_DEVICE=<serial>`.
0.2 Di app original `com.anggastudio.jembooth`, buka layout `strip_duo_2`
    (2 slot, masing-masing 536x520 di data plain) dan ambil tiga capture 480x1080
    ke direktori sementara `/tmp/skin_geom_probe/`:
    - `plain.png` — skin Plain;
    - `normal.png` — skin `Soft Dots` (normal, tanpa `bands`);
    - `theme.png` — skin `Happy Thanksgiving` (`bands`).
    Perintah per capture (app original, bukan repo ini):
    `adb -s $PREVIEW_DEVICE exec-out screencap -p > /tmp/skin_geom_probe/<nama>.png`.
    Ulang untuk layout `grid_pair_2` (2 slot) sebagai sampel kedua.
0.3 Ukur rect slot tiap capture dengan kreatif dan terukur, tanpa menambah
    alat baru: `python3 tools/canvas_bbox.py --design 1080 1290
    /tmp/skin_geom_probe/plain.png`. Alat ini mencetak frame kolom/baris; rect
    slot dibaca dari batas bingkai cream/grey pada capture. Kalau `canvas_bbox`
    tidak memisahkan slot per slot pada `theme.png` (band jadi satu
    komponen), potong capture per slot dengan `python3 - <<'PY'` + PIL
    (tersedia: dipakai `check_coverage.py` sebelumnya) dan catat bounding box
    kotak cream/grey per slot ke `/tmp/skin_geom_probe/rects.csv` dengan kolom
    `layout,skin,slot,x0,y0,x1,y1`.
0.4 Hitung delta per slot: rect `theme.png` vs rect `plain.png`, dan rect
    `normal.png` vs `plain.png`, dalam design (skala = frame lebar/1080).
    Tulis hasil ke `/tmp/skin_geom_probe/result.md`.
0.5 Keputusan (gembok; tulis baris terpilih di `result.md`):
    - **Bila |delta| ≤ 5 design di semua slot** (hipotesis kerja — unverified
      sampai Fase 0 diukur: ya) → Fase 1
      memakai `layout.slots` untuk semua skin, band tetap digambar
      `_SlotBandPainter` seperti sekarang. Lanjut normal.
    - **Bila |delta| > 5 design pada skin header/footer** → hentikan eksekusi
      dan lapor angka: berarti app original memang menggeser kotak foto.
      Plan ini tidak boleh dilanjutkan tanpa revisi; jangan mengubah data untuk
      memaksa lolos.
    - Skin normal yang selisih >5 saja: tetap lanjut Fase 1 (normal sudah
      memakai `layout.slots`), dan catat sebagai temuan.
0.6 Simpan tiga capture + `rects.csv` + `result.md` di
    `ref_skin_geometry/strip_duo_2/` dan `ref_skin_geometry/grid_pair_2/`
    (direktori baru, ikut di-commit fase ini) lalu centang checklist Fase 0.

Selesai bila: `result.md` berisi delta terukur per slot untuk dua layout dan
keputusan baris 0.5 tertulis.

### Fase 1 — resolver memakai `layout.slots` untuk semua skin (kode)

Prasyarat: Fase 0 selesai, keputusan = "|delta| ≤ 5". **Tidak terpenuhi —
tidak dieksekusi.**

1.1 `lib/widgets/canvas/slot_geometry.dart`: hapus pemilihan `themeSlots`.
    - `_source` menjadi `List<SlotRect> get _source => layout.slots;` dan
      doc-comment class ditulis ulang: "Satu sumber geometri untuk semua
      skin: `layout.slots`. Skin mengganti dressing saja; `themeSlots` tidak
      dibaca lagi (shape lama di data, lihat Fase 3)." Hapus
      `get isThemed` bila tidak ada pemakai lain di file itu.
    - `resolve` tidak berubah: tetap fallback `fallback` bila indeks di luar
      rentang.
    - Field `skin` di class: hapus bila setelah 1.1 tidak dibaca (constructor
      jadi `SlotGeometryResolver({required this.layout})`).
1.2 `lib/widgets/canvas/template_canvas_view.dart:70`: sesuaikan konstruktor
    (`SlotGeometryResolver(layout: layout)`). Cek `rg -n
    "SlotGeometryResolver\(" lib test` — harus hanya baris ini.
1.3 Konsekuensi yang harus diterima implementer (bukan bug): radius slot
    themed kini mengikuti `slots` (`cornerRadius` authored, fallback
    `kSlotRadiusFactor` di `slot_style.dart:153-158`), bukan radius
    `themeSlots`. Jangan menambah override radius khusus themed — kalau
    Fase 0 menunjukkan radius themed berbeda >5 design, catat di `Result`
    laporan akhir dan biarkan sebagai temuan.
1.4 Jangan sentuh: `slot_style.dart` (band, plain branch, konstanta `kPlain*`),
    `slot_tile.dart` (band tetap `_SlotBandPainter` di dalam slot), data
    `plain`, `photo_adjust.dart`.

Selesai bila: `flutter analyze lib test` bersih dan
`flutter test test/slot_crop_persist_test.dart test/slot_tap_test.dart test/preview_screen_test.dart`
lulus.

### Fase 2 — buang cabang mati `slot` chrome (kode, data-only safe)

Prasyarat: Fase 1 selesai. **Tidak dieksekusi.**

2.1 Bukti tidak ada data yang kena: `rg -n '"slot"\s*:' assets/templates/skins.json assets/templates/skins/themes.json`
    harus hanya menemukan `happy_thanksgiving` (yang juga punya `bands`).
    Bila muncul skin lain tanpa `bands`, lewati 2.2 dan catat di `Result`.
2.2 `lib/widgets/canvas/slot_style.dart`: hapus blok `if (chrome != null) {
    ... }` (sekitar `:198-214`) beserta variabel `chrome` dan komentar
    "Skin chrome" di atasnya. `plain` tetap dihitung dari `win == null` saja —
    perhatikan PEMILIK DATA: `plain` untuk skin tanpa `window` tetap plain.
2.3 `rg -n "chrome|slot'" lib/widgets/canvas/slot_style.dart` — tidak boleh
    tersisa referensi ke key `slot`.
2.4 `tools/migrate_plain.py:37-71` (generator `themeSlots`) dan
    `tools/canvas_bbox.py:582-583` (`mapped_slots` dengan cabang themeSlots):
    hapus cabang `themed`/`themeSlots`, `mapped_slots` mengembalikan
    `layout["slots"]` apa adanya. Jangan mengubah `parity_audit.py` /
    `plain_audit.py` lain-lain: keduanya memanggil `mapped_slots`, jadi
    ikut otomatis. `tools/migrate_plain.py` seluruhnya dihapus (satu-shot
    migrasi yang sudah selesai; input `plain_measured.json` tetap ada untuk
    jejak).

Selesai bila: analyze bersih, test Fase 1 masih lulus, dan
`python3 tools/parity_audit.py --category polaroid` berjalan sampai selesai
(angka boleh berubah — itu ekspektasi Fase 1; yang dicek hanya tidak error di
import/`mapped_slots`).

### Fase 3 — rapikan data `themeSlots` (JSON)

Prasyarat: Fase 1-2 selesai dan terverifikasi. **Tidak dieksekusi;** setelah
Fase 0 gagal, `themeSlots` tetap dipakai renderer dan tetap akurat (≤ 4.8
design terhadap app original), jadi tidak ada yang perlu dirapikan.

3.1 Putuskan dari hasil Fase 4 (visual) — default plan: **pertahankan data**
    `themeSlots` di `assets/templates/templates.json` (tidak dibaca renderer,
    tapi nol risiko data loss). Hapus field `themeSlots` di
    `lib/core/catalogue/models.dart` (deklarasi `:144`, parsing `:175-177`)
    HANYA bila `rg -n "themeSlots" lib tools` kosong setelah Fase 1-2.
    Bila masih ada pemakai (mis. skrip audit yang sengaja membaca data mentah
    via JSON, bukan model), biarkan field model dan cukup catat.
3.2 Jangan menulis ulang `templates.json` di fase ini. Penghapusan massal
    `themeSlots` dari 104 layout hanya boleh lewat commit terpisah setelah
    user menyetujui hasil visual (catat sebagai item terbuka di `Result`).

Selesai bila: `rg -n "themeSlots" lib` kosong ATAU field model + alasan
pemakaian tercatat di `Result`.

### Fase 4 — verifikasi (wajib sebelum menyatakan selesai)

Prasyarat: Fase 1-3. **Tidak dieksekusi** (tidak ada perubahan kode untuk
diverifikasi).

4.1 Test baru `test/slot_geometry_test.dart` (nama baru; tidak ada test
    serupa — `rg -ln "SlotGeometryResolver" test/` kosong):
    - load `assets/templates/templates.json` lewat `loadCatalogue()` (pola
      `test/caption_test.dart:22-44`);
    - untuk setiap `catalogue.templates`: resolver dengan skin `plain`, satu
      skin normal (`soft_dots`), satu skin themed (`happy_thanksgiving`);
    - assert `resolve(i, layout.slots[i])` untuk semua `i` menghasilkan
      x/y/w/h/rotation/cornerRadius identik ketiganya dan identik dengan
      `layout.slots[i]`.
    - assert kedua: `SlotStyle.resolve` untuk tiga skin itu pada layout
      `strip_duo_2` dengan `scale: 1.0`, `geometry` dari resolver, dan
      `selected: false`: plain → `frameBand == 0`, `fillColor ==
      kPlainSlotFill`, `plusColor == kPlainPlusColor`, `plain == true`;
      normal (`soft_dots`) → `frameBand == 0`, `plain == false`, `themed ==
      false`; themed (`happy_thanksgiving`) → `frameBand > 0`, `themed ==
      true`. Ini mengunci plain tanpa mengubahnya (data `soft_dots` dan
      `happy_thanksgiving` sama-sama ber-`background` terang, jadi
      `showEmptyBorder` untuk normal sudah `false` di kedua kasus).
4.2 Jalankan test sempit:
    `flutter test test/slot_geometry_test.dart test/slot_crop_persist_test.dart test/slot_tap_test.dart test/preview_screen_test.dart`
    (jangan full suite).
4.3 Regresi plain (device): `PREVIEW_DEVICE=<serial> python3
    tools/capture_plain_app.py --layouts strip_duo_2,grid_pair_2,polaroid_1`
    lalu `python3 tools/plain_audit.py --layout strip_duo_2` dst. Ekspektasi:
    delta edge ≤5 design dan warna `#F2F2F2`/`#BDBDBD` exact — angka sama
    dengan `ref_plain/plain_audit_baseline.csv` untuk layout yang ada di
    baseline.
4.4 Bukti themed: di device, `PREVIEW_SKIN=happy_thanksgiving
    tools/preview.sh run strip_duo_2` lalu `tools/preview.sh capture
    themed_after`; ulangi `PREVIEW_SKIN=plain`, `PREVIEW_SKIN=soft_dots`.
    Bandingkan tiga PNG dengan `python3 - <<'PY'` + PIL: hitung mask kotak
    foto (area di dalam band) per capture dan IoU antar pasangan. Ekspektasi
    IoU ≥ 0.99 antara plain, normal, dan themed. Simpan angka di `Result`.
    Bila tidak ada device, tulis explicitly di `Result`: "bukti visual tidak
    dijalankan, alasan: <…>" dan jangan centang 4.4.
4.5 Catat hasil angka + nama file test + perintah di `Result`. Centang semua
    checklist yang benar-benar dieksekusi.

Selesai bila: 4.1-4.3 lulus, dan 4.4 punya angka atau pernyataan eksplisit
kenapa tidak bisa dijalankan.

## Critical files & anchors

| file | anchor | kenapa |
|---|---|---|
| `lib/widgets/canvas/slot_geometry.dart` | `_source` `:39-45`, `isThemed` `:36` | satu-satunya pemilih geometri |
| `lib/widgets/canvas/template_canvas_view.dart` | `:70` | satu-satunya instansiasi resolver |
| `lib/widgets/canvas/slot_style.dart` | `plain` `:147`, band `:153-186`, chrome `:198-214`, konstruktor hasil `:218-233` | membuktikan plain tak berubah; hapus dead branch |
| `assets/templates/templates.json` | setiap layout: `slots` + `themeSlots` | sumber data; `themeSlots` tidak lagi dibaca |
| `tools/canvas_bbox.py` | `mapped_slots` `:572-583` | cermin Python yang harus sinkron |

## Checklist eksekusi

- [x] Fase 0: tiga capture original (`plain`/`normal`/`theme`) untuk `strip_duo_2` dan `grid_pair_2` di `ref_skin_geometry/` — **sebagian**: dipakai capture original yang sudah ada (`plain` + `theme` untuk `grid_pair_2`, `plain` untuk `strip_duo_2`); `normal` dan `strip_duo_2` bertema tidak bisa dibuat karena app original crash (NPE) saat menambah foto, lihat `ref_skin_geometry/result.md`
- [x] Fase 0: `rects.csv` + `result.md` berisi delta design dan keputusan baris 0.5 — **keputusan: BERHENTI** (0/51 slot ≤ 5 design)
- [x] Plan disalin ke `docs/SKIN_GEOMETRY_UNIFY_PLAN.md` dan di-commit bersama Fase 0
- [ ] Fase 1: `SlotGeometryResolver` hanya memakai `layout.slots` — **tidak dijalankan** (gate 0.5 gagal)
- [ ] Fase 1: analyze + 3 test sempit lulus — tidak dijalankan
- [ ] Fase 2: blok `slot` chrome dihapus dari `slot_style.dart` — tidak dijalankan
- [ ] Fase 2: `mapped_slots` cermin disederhanakan, `migrate_plain.py` dihapus, `parity_audit.py` jalan — tidak dijalankan
- [ ] Fase 3: `rg -n "themeSlots" lib` kosong atau alasan tercatat — tidak dijalankan (data tetap dipakai)
- [ ] Fase 4: `test/slot_geometry_test.dart` dibuat dan lulus — tidak dijalankan
- [ ] Fase 4: plain audit tidak regresi vs baseline — tidak dijalankan
- [ ] Fase 4: screenshot tiga skin dengan IoU kotak foto (atau alasan eksplisit) — tidak dijalankan
- [x] `Result` terisi angka + commit per fase (satu commit untuk Fase 0)

## Result (isi saat eksekusi)

### Fase 0
- device, serial, tanggal: Waydroid `192.168.240.112:5555`
  (lineage_waydroid_x86_64, Android user 0), 2026-12-02. App original
  `com.anggastudio.jembooth`.
- delta per slot (design) — 22 layout berpasangan, 51 slot:
  median `max|delta|` **+215.3** (min 65.8, max 611.1); median per edge
  `dx0 +41.9`, `dy0 +149.8`, `dx1 −47.6`, `dy1 −49.7`. **0/51 slot** dengan
  `max|delta| ≤ 5`. Layout 2 slot bersih: `grid_pair_2` 198.4/277.8,
  `grid_square_pair_2` 149.8/215.3, `polaroid_side_2` 65.8/65.8.
  Detail: `ref_skin_geometry/rects.csv`.
- validasi pengukuran: `themeSlots` vs ring terukur = 2.4 design
  (`grid_pair_2`), 4.8 (`grid_square_pair_2`), 2.4 (`polaroid_side_2`);
  median 4.8 semua layout. Pipeline benar, data `themeSlots` akurat.
- keputusan 0.5: **baris kedua — hentikan eksekusi.** App original memang
  menggeser/mengecilkan kotak foto pada skin `bands`; menyamakan geometri
  akan menaruh foto di atas judul dan dekor skin.

### Fase 1
- commit: —
- analyze/test: tidak dijalankan (gate 0.5 gagal)

### Fase 2
- commit: —
- `parity_audit.py` exit: tidak dijalankan

### Fase 3
- keputusan `themeSlots`: **dipertahankan** (masih dibaca resolver; akurat
  ≤ 4.8 design terhadap app original)

### Fase 4
- `flutter test ...` output: tidak dijalankan (tidak ada perubahan kode)
- plain audit median/p90/baseline diff: tidak dijalankan
- IoU plain-normal-themed: tidak dijalankan — capture live baru mustahil di
  device ini (tab `Layout`/`Bingkai` terkunci sampai ada foto; menambah foto
  lewat galeri membuat app original crash `NullPointerException`), bukti
  memakai capture original yang sudah ada di `ref_plain/` dan
  `ref_thanksgiving/`.

## Assumptions & contingencies

- **App original memakai kotak foto yang sama** — **GAGAL di Fase 0**:
  original menggeser kotak foto pada skin `bands` (0/51 slot ≤ 5 design).
  Eksekusi berhenti sebelum Fase 1 sesuai baris 0.5.
- **Device capture tersedia** — Waydroid RUNNING dan device online, tetapi
  UI app original tidak bisa dipakai untuk capture baru (crash NPE saat
  memilih foto); capture lama di repo dipakai sebagai bukti.
- **`themeSlots` tidak dibutuhkan UI lain** — tidak relevan: `themeSlots`
  tetap dipakai renderer untuk skin `bands`.
- **Radius themed ikut berubah** karena mengikuti `slots`; tidak relevan
  (Fase 1 tidak dijalankan).
- **`flutter analyze`/`flutter test` butuh `flutter pub get`** — tidak
  dijalankan karena tidak ada perubahan kode Dart.
- **Commit** pakai eval `commit` namespace per fase; Fase 0 = satu commit
  (plan doc + `ref_skin_geometry/`).

## Batasan

- Jangan ubah `plain` (data maupun render), `photo_adjust.dart` cabang plain,
  locale/strings, router, atau schema `Project`.
- Jangan jalankan full test suite.
- Jangan hapus data `themeSlots` tanpa persetujuan user setelah bukti visual.

## Item terbuka untuk user

1. Plan mengasumsikan original memakai satu kotak foto untuk semua skin.
   Kenyataan: skin `bands` menggeser kotak foto turun 150 design (median) dan
   mengubah tinggi hingga 611 design, untuk memberi ruang judul + dekor.
   Pilih salah satu sebelum plan dijalankan ulang:
   - **A. Ikuti original** (status quo): skin `bands` tetap memakai
     `themeSlots`. Tidak ada perubahan kode; satu-satunya pekerjaan yang
     berguna adalah menambah test pengunci `test/slot_geometry_test.dart`
     versi "plain memakai `layout.slots`, themed memakai `themeSlots`".
   - **B. Satu kotak foto untuk semua skin** (tujuan plan asli): diterima
     sebagai divergensi produk — foto akan menutup judul/dekor skin `bands`,
     jadi skin `bands` harus didesain ulang (judul/dekor dipindah ke luar
     area slot) sebelum atau bersama Fase 1.
2. `tools/migrate_plain.py` dan cabang `themeSlots` di
   `tools/canvas_bbox.py:mapped_slots` tetap dipakai/diperlukan; jangan
   dihapus selama opsi A.
