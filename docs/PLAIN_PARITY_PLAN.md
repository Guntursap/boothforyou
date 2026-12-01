# Plan: paritas skin Plain terhadap app original

Status: **belum dieksekusi** (ditulis 2026-12-01, untuk sesi baru).
Pemilik keputusan: user. Toleransi yang disetujui: **5 design** untuk geometri,
caption mengikuti **locale app** (bukan hard-code Indonesia).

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

- [ ] Fase 1: `PREVIEW_LOCALE` + `PREVIEW_ALL` di preview & supervisor
- [ ] Fase 1: `tools/capture_plain_app.py`
- [ ] Fase 1: `tools/plain_audit.py`
- [ ] Fase 1: baseline capture 100 layout + audit tercatat
- [ ] Fase 2: bulan per locale + hapus nol di depan
- [ ] Fase 2: `test/caption_resolve_test.dart` lulus
- [ ] Fase 2: verifikasi caption di device (Δ ≤5 design)
- [ ] Fase 3: radius/warna/kanvas plain sesuai audit
- [ ] Fase 4: `plain_audit` bersih (≤5 design, warna exact)
- [ ] Fase 4: `parity_audit` tidak berubah
- [ ] Fase 4: commit per fase + doc diperbarui
