# Plan: paritas skin Plain terhadap app original

Status: **selesai dieksekusi** (2026-12-02). Toleransi geometri **5 design**;
caption mengikuti **locale app**. Hasil akhir ada di bagian "Hasil eksekusi".

## Tujuan

Render skin `plain` di repo ini identik dengan capture plain dari app original
(`com.anggastudio.jembooth`) yang tersimpan di `ref_plain/layouts/` — untuk
tiap layout: posisi/ukuran slot, warna, radius, plus, dan caption.

## Kondisi awal (sudah selesai, jangan diulang)

Commit yang sudah ada:

| sha | isi |
|---|---|
| `2616038` | `feat(parity): author plain slot geometry per skin type` — `slots` (plain) + `themeSlots`, resolver pilih per tipe skin, chrome plain, tools, `ref_plain/` |
| `96d32be` | `fix(parity): plain geometry for the four seasonal presets` |
| `66d2225` | `fix(parity): plain rects for two collages from measured spans` |
| `ed9d67e` | `docs(parity): record why collage_pile_3 stays approximate` |

Yang sudah benar (terverifikasi di device):

- Geometri slot plain = hasil ukur `ref_plain/plain_measured.json`, delta ≤3 px
  pada baris yang sama untuk `polaroid_1`, `strip_classic_3`, `grid_pair_2`,
  `collage_wall_6`, `collage_scatter_4`.
- Chrome plain: fill `#F2F2F2`, tanpa frame, plus `#BDBDBD` arm
  `0.117 × short side`, bar `0.18` (`slot_style.dart`).
- Skin tema tidak berubah: `parity_audit` 376/376 slot, median delta 0.0.
- `collage_pile_3` satu-satunya data perkiraan (lihat "Batasan").

Yang **belum** benar / belum diukur:

1. Caption: kita `01 DEC 2026`, original `1 DES 2026`.
   - `lib/core/catalogue/models.dart:87` memakai `padLeft(2,'0')`.
   - `_months` hard-code Inggris dan tidak ikut locale.
2. Belum ada audit kuantitatif plain (radius, warna, caption, bbox kanvas).
3. Belum ada batch capture plain untuk 100 layout (baru beberapa layout manual).

## Fase 1 — harness + alat ukur

Tujuan: bisa mengukur render plain kita vs `ref_plain/` untuk 100 layout.

1. `lib/features/preview/preview_screen.dart`
   - `PREVIEW_LOCALE`: `String.fromEnvironment`, dipakai untuk memaksa locale
     preview (nilai `id` saat A/B). Terapkan lewat provider locale saat
     membangun preview (mis. `ProviderScope` override di `preview_app.dart`).
   - `PREVIEW_ALL`: mode siklus. `Timer.periodic(3s)`, indeks berjalan pada
     `catalogue.templates` yang diurutkan `id`, tiap ganti panggil
     `debugPrint('[preview-all] <layoutId>')`. Preview sudah punya
     `EditorController` per layout — buat ulang controller saat indeks berubah
     (lepas yang lama dengan `_release()`).
2. `tools/preview_supervisor.sh`: teruskan `PREVIEW_LOCALE` dan `PREVIEW_ALL`
   sebagai `--dart-define` (pola `skin_arg` yang sudah ada).
3. `tools/capture_plain_app.py` (baru):
   - build/run sekali dengan `PREVIEW_ALL=1 PREVIEW_SKIN=plain PREVIEW_LOCALE=id`
     lewat `tools/preview.sh run`, lalu untuk tiap id yang muncul di
     `adb logcat -d -s flutter:I` ambil `adb exec-out screencap -p` →
     `preview/plain/<id>.png`.
   - tunggu 2 kali kemunculan id yang sama sebelum capture? Cukup: baca log,
     jika id baru, `sleep 1.2`, capture, lanjut. Simpan `preview/plain/index.json`
     (id → waktu capture).
4. `tools/plain_audit.py` (baru): untuk tiap layout dengan capture,
   bandingkan `preview/plain/<id>.png` vs `ref_plain/layouts/<id>.png`:
   - kanvas: bbox kartu (piksel putih `#FFFFFF` atau abu `#F2F2F2`, latar app
     gelap) → skala design = bbox/`canvas`.
   - slot: **pakai span**, jangan `label()` mentah. Ambil baris pada
     `y = centre` tiap slot (±7 px toleransi), runs piksel "ink"
     (`#F2F2F2` ±8 atau `#BDBDBD` ±16), pilih run yang memuat `x` centre;
     ulangi per kolom untuk `y/h`. Metode ini yang terbukti (blob
     `label()` di plain *merge* slot yang berdekatan).
   - radius: di sudut kiri-atas slot, cari jarak dari tepi ke titik pertama
     piksel fill per baris → fit lingkaran; ambil median.
   - warna: modus warna di dalam slot (harus `242,242,242`) dan warna plus
     (harus `189,189,189`).
   - caption: bbox piksel gelap di area bawah kanvas + apakah ada.
   - output: tabel per layout (Δx0,y0,x1,y1, Δradius, Δcaption bbox, warna
     OK/NO), CSV (`--csv`), dan ringkasan `median/p90/<=5` per kategori.
5. Jalankan baseline: `python3 tools/plain_audit.py --csv /tmp/plain_baseline.csv`.
   Simpan hasil di komentar dokumen ini atau `ref_plain/plain_audit_baseline.csv`.

Selesai bila: 100 layout punya capture plain (build sekali), audit jalan,
dan baseline tercatat.

## Fase 2 — caption

1. `lib/core/catalogue/models.dart`
   - hapus `padLeft(2,'0')` → hari tanpa nol (`1 DES 2026`), sesuai `AGENTS.md`.
   - ganti `_months` konstan dengan tabel per locale (`id,en,ar,de,es,fr,hi,ja,
     ko,pt,ru,th,tr,vi,zh`) — singkatan yang dipakai app original per bahasa
     (untuk `id`: `JAN FEB MAR APR MEI JUN JUL AGU SEP OKT NOV DES`).
   - `resolve(DateTime now, {String locale = 'en'})`; pemanggil di
     `template_canvas_view.dart` meneruskan locale aktif (`Localizations.localeOf`
     atau provider locale app).
2. Test: `test/caption_resolve_test.dart` — `id` → `1 DES 2026`,
   `en` → `1 Dec 2026`, dan `uppercase: true` → `1 DES 2026` / `1 DEC 2026`.
3. Verifikasi visual: capture ulang layout bercaption (`polaroid_1`,
   `single_frame_1`, `single_postcard_1`, `grid_quad_card_4`,
   `strip_classic_3`) dengan `PREVIEW_LOCALE=id`, bandingkan bbox caption
   (Δ ≤5 design) dan pastikan tidak ada nol di depan.

Selesai bila: teks caption sama untuk locale `id`, bbox ≤5 design, test lulus.

## Fase 3 — chrome plain

1. Radius: audit mengukur radius original per layout. Jika
   `0.066 × shortSide` meleset >2 design pada mayoritas layout, ukur rasio
   sebenarnya lalu ganti `kSlotRadiusFactor` (satu konstanta, bukan per layout).
   Layout dengan `cornerRadius` authored tetap memakai nilai authored.
2. Fill/plus: audit memverifikasi `#F2F2F2` / `#BDBDBD` exact dan arm 0.117,
   bar 0.18. Ganti hanya kalau hasil ukur berbeda.
3. Kanvas: pastikan `layout.background` dipakai apa adanya — tanpa inset,
   tanpa border, tanpa radius pada tepi kanvas.
4. Ulangi audit sampai kriteria fase 4 terpenuhi.

Selesai bila: radius Δ ≤2 design, warna exact, geometri ≤5 design.

## Fase 4 — verifikasi & commit

Perintah (dari root repo, device `192.168.240.112:5555`):

```sh
adb -s 192.168.240.112:5555 shell wm size 1080x2400    # presisi ~1 design/px
adb -s 192.168.240.112:5555 shell wm density 420
PREVIEW_DEVICE=192.168.240.112:5555 python3 tools/capture_plain_app.py
python3 tools/plain_audit.py --csv /tmp/plain_final.csv
python3 tools/parity_audit.py --csv /tmp/theme.csv     # regresi skin tema
flutter analyze --no-pub
flutter test test/caption_resolve_test.dart
adb -s 192.168.240.112:5555 shell wm size reset
adb -s 192.168.240.112:5555 shell wm density reset
```

Kriteria terima:

- `plain_audit`: semua slot `|Δ| ≤ 5` design; warna exact; radius ≤2; caption
  bbox ≤5 dan tanpa nol di depan.
- `parity_audit`: sama dengan baseline commit `ed9d67e` (median 0.0, p90 ≤2.0);
  `themeSlots` tidak berubah sama sekali.
- `flutter analyze` bersih, test caption lulus.
- Commit per fase (alat+harness, caption, chrome, docs) memakai `commit` eval
  namespace, bukan `git add`.

## Batasan yang sudah diketahui (jangan diulang)

- `collage_pile_3`: hanya 2 dari 3 tanda plus terlihat; jalur foto diblokir
  karena pemilih file sistem menutup app (fokus balik ke launcher, 2×).
  Statusnya `approximate` di audit, bukan gagal senyap.
- `label()` (connected component) menggabungkan slot yang berdekatan pada
  capture plain → selalu pakai span untuk slot.
- Preview memakai `--dart-define`, jadi ganti layout = rebuild (~45 s).
  Karena itu `PREVIEW_ALL` + logcat diperlukan untuk 100 layout.
- Layout PRO tetap bisa dibuka di app original (tidak perlu akun Pro).
- `wm size/density` harus direset setelah selesai; kalau tidak, capture
  original dan clone tidak sebanding.
- `PREVIEW_SKIN=plain` sudah ada di `tools/preview_supervisor.sh`.
- `graphify-out/cache/last_query_stamp` jangan ikut di-commit.

## Peta file

| file | peran |
|---|---|
| `assets/templates/templates.json` | `slots` (plain) + `themeSlots` (tema) per layout |
| `lib/widgets/canvas/slot_geometry.dart` | pilih set rect berdasarkan `skin.bands` |
| `lib/widgets/canvas/slot_style.dart` | chrome plain (`#F2F2F2`, plus `#BDBDBD`, tanpa frame), radius |
| `lib/widgets/canvas/slot_tile.dart` | gambar band di luar clip; plain tanpa band |
| `lib/core/catalogue/models.dart` | `CaptionDef.resolve` (fase 2) |
| `lib/features/preview/preview_screen.dart` | `PREVIEW_LOCALE`, `PREVIEW_ALL` |
| `tools/preview_supervisor.sh` | teruskan define baru |
| `tools/capture_plain_app.py` | batch capture plain (baru) |
| `tools/plain_audit.py` | audit plain vs `ref_plain/` (baru) |
| `tools/capture_plain.py`, `measure_plain.py`, `migrate_plain.py` | alat lama: capture per layout, ukur satu capture, tulis ulang data |
| `ref_plain/layouts/` | 100 capture plain app original |
| `ref_plain/plain_measured.json` | hasil ukur plain per layout |
| `docs/PARITY_HANDOFF.md` | catatan paritas tema + temuan plain |

## Checklist eksekusi

- [x] Fase 1: `PREVIEW_LOCALE` + `PREVIEW_ALL` di preview & supervisor
- [x] Fase 1: `tools/capture_plain_app.py`
- [x] Fase 1: `tools/plain_audit.py`
- [x] Fase 1: baseline capture 100 layout + audit tercatat
- [x] Fase 2: bulan per locale + hapus nol di depan
- [x] Fase 2: `test/caption_resolve_test.dart` lulus
- [x] Fase 2: verifikasi caption di device (Δ ≤5 design)
- [x] Fase 3: radius/warna/kanvas plain sesuai audit
- [x] Fase 4: `plain_audit` bersih (≤5 design, warna exact)
- [x] Fase 4: `parity_audit` tidak berubah
- [x] Fase 4: commit per fase + doc diperbarui

## Hasil eksekusi (2026-12-02)

Capture: satu build `PREVIEW_ALL=1 PREVIEW_SKIN=plain PREVIEW_LOCALE=id`,
104 layout tersiklus 3 s; 104 PNG di `preview/plain/` + `index.json`.
4 template tidak punya capture original (`dear_diary`, `happy_halloween`,
`little_moments`, `polka_day`) sehingga 100 layout diaudit.

Angka audit akhir (`python3 tools/plain_audit.py --csv /tmp/plain_final.csv`):

| metrik | hasil |
|---|---|
| layout diaudit | 100 (4 tanpa ref) |
| slot terukur | 359/359 |
| geometri \|Δ\| ≤5 | x0 359/359, y0 359/359, x1 359/359, y1 359/359 |
| median / p90 \|Δ\| | x0 0.79 / 1.11 · y0 0.54 / 1.15 · x1 0.84 / 1.11 · y1 0.84 / 1.11 |
| radius ≤2 | 312/312, median 0.00 |
| plus length \|Δ\| ≤5 | 713/718 bar lengths, median 0.44 |
| warna fill exact | 359/359 `#F2F2F2` |
| warna plus exact | 359/359 `#BDBDBD` |
| caption bbox ≤5 | 56/56 (median x0 1.91, y0 1.62, x1 0.30, y1 1.69) |
| max per kategori | collage 4.43, grid 2.21, polaroid 4.76, single 4.06, story 2.25, strip 3.69 |

Baseline pra-perbaikan disimpan di `ref_plain/plain_audit_baseline.csv`.

`python3 tools/parity_audit.py --csv /tmp/theme_final.csv` identik dengan
baseline `ed9d67e`: 376/376 slot, median 0.0, p90 2.0; CSV byte-identik
(`cmp`), `themeSlots` tidak disentuh.

`flutter analyze --no-pub`: No issues found. `flutter test` untuk caption,
widget, preview, editor: 20 test lulus. Device dikembalikan ke
`Physical size: 480x1080` / `Physical density: 180`.

### Lima collage yang slot-nya menyatu

Lima layout ini tidak bisa diukur per-slot dengan span: slot-slotnya
**saling menimpa** di capture original sehingga mask fill menyatu jadi
satu komponen (`canvas_bbox.label`: 1–2 komponen untuk 2–5 slot). Span
lewat satu slot ikut menembus tetangganya. Verdict-nya sekarang memakai
**slot-mask IoU** (union seluruh slot, mask `130..248`), bukan span:

| layout | alasan | IoU |
|---|---|---|
| `collage_overlap_2` | 2 kartu besar saling menimpa, 1 komponen | 0.9849 |
| `collage_pile_3` | hanya 2 dari 3 tanda plus terlihat | 0.9916 |
| `collage_scatter_4` | 4 kartu jadi 2 komponen (pasangan atas/bawah) | 0.9827 |
| `collage_scatter_5` | 5 kartu jadi 1 komponen | 0.9849 |
| `collage_venn_3` | 3 lingkaran venn menyatu jadi 1 komponen | 0.9902 |

Kelima rect-nya di-fit ulang terhadap mask original (coordinate descent,
rotasi tetap); sebelumnya IoU 0.90–0.97, sekarang 0.983–0.992 (ambang
0.97). `collage_steps_4`, `collage_center_5`, dan `collage_wall_6` lolos
span ≤5.

### Catatan implementasi

- Plain `slots` untuk layout miring menyimpan **AABB**; data
  `strip_tilt_3/4`, `single_tilt_1`, `story_tilt_3`, `grid_scrapbook_3`
  dikonversi ke rect kartu (invers AABB, sudut absolut), lalu renderer tetap
  memutar rect itu.
- Radius plain untuk slot tanpa `cornerRadius` diubah ke 0
  (`kPlainRadiusFactor`); skin tema tetap `0.066` (`kSlotRadiusFactor`).
  Layout bulat memakai `cornerRadius` hasil ukur (`strip_round_4`,
  `story_round_3`, `collage_ring_7`, `single_capsule_1`, `single_soft_1`).
- Caption: `CaptionDef.resolve(now, locale:)` memakai tabel bulan 15 locale,
  hari tanpa nol (`1 DES 2026`), dan `CaptionPill` memusatkan teks di rect
  caption (sisi kiri/kanan mengikuti `align`).
- Plus plain: dua bar 189-grey berujung bulat, panjang `0.26 × short side`
  (terukur 0.258–0.261), tebal `0.09 × panjang`, plus kotak inti
  `#939393` di persilangan (`kPlainPlusFactor`, `kPlainPlusBar`,
  `kPlainPlusCore`). Sebelumnya panjangnya separuh dan berujung kotak.

### Commit

| sha | isi |
|---|---|
| `2f7ee89` | harness preview (`PREVIEW_LOCALE`/`PREVIEW_ALL`), `capture_plain_app.py`, `plain_audit.py`, caption per locale + centering, radius plain |
| `30800a0` | data plain: rect tilt dari span, collage `steps`/`center`, radius slot bulat |
| `6be37ab` | plus plain (panjang/tebal/ujung bulat/inti) + refit lima collage + audit plus & IoU |
| (doc ini) | status, angka audit akhir, batasan, daftar commit |
