Kamu melanjutkan pekerjaan di repo `/home/it-mobile/development/projects/jembooth`
(Flutter + Riverpod 3, app "Jembooth"). Baca `AGENTS.md` repo dulu.

TUGAS: eksekusi tuntas rencana di `docs/PLAIN_PARITY_PLAN.md`, Fase 1 sampai Fase 4,
tanpa berhenti dan tanpa bertanya. Pemilik sedang tidur; ambil sendiri keputusan
teknis mengikuti dokumen itu. Jangan berhenti selama masih ada langkah yang bisa
dikerjakan. Kalau satu langkah gagal, cari pendekatan lain (ukur ulang, baca kode,
alternatif yang dijelaskan di dokumen) dan catat hasilnya — jangan menyerahkan
pekerjaan setengah, jangan bikin stub/TODO.

ATURAN TETAP
- Toleransi geometri plain: 5 design. Caption mengikuti locale app (bukan hard-code
  bahasa Indonesia).
- Sumber kebenaran plain: `ref_plain/layouts/` + `ref_plain/plain_measured.json`.
  Jangan mengarang angka; yang tidak bisa diukur ditandai `approximate`.
- Ukur slot dengan metode SPAN (dijelaskan di dokumen). JANGAN pakai `label()`
  mentah — blob-nya menggabungkan slot yang berdekatan.
- Commit HANYA lewat eval `commit` namespace: `d = await commit.draft()`,
  `await d.take(path)`, `await d.commit(subject, [body])`. Jangan `git add`,
  `git commit`, `git stash`, `git checkout --`.
- Jangan commit `graphify-out/`.
- Jangan mengubah `themeSlots` maupun data plain 100 layout yang sudah terverifikasi
  tanpa alasan terukur; kalau mengubah, jelaskan di body commit.
- Setelah tiap fase jalankan `python3 tools/parity_audit.py --csv /tmp/theme.csv`
  dan pastikan hasilnya sama dengan baseline commit `ed9d67e`
  (376/376 slot, median delta 0.0, p90 ≤2.0).
- Device: `PREVIEW_DEVICE=192.168.240.112:5555` (WayDroid). Sebelum capture
  `adb -s 192.168.240.112:5555 shell wm size 1080x2400` dan
  `wm density 420`; WAJIB reset di akhir (`wm size reset`, `wm density reset`).
- Matikan proses `flutter run` / `preview_supervisor.sh` / `tail -f preview/.run_in`
  yang tertinggal setiap kali selesai memakai device.
- `flutter analyze --no-pub` harus "No issues found!" sebelum commit terakhir tiap fase.

URUTAN KERJA
1. Baca `docs/PLAIN_PARITY_PLAN.md` sekali. Kerjakan fase demi fase. Centang
   checklist di dokumen itu setiap butir selesai, dan commit dokumen bersama fasenya.
2. FASE 1 — pakai subagent paralel (tool `task`, satu batch `tasks[]`, agen `task`):
   - Subagent A: menulis `tools/plain_audit.py` sesuai spesifikasi di dokumen
     (kanvas, slot via span, radius, warna, caption bbox; keluaran tabel + `--csv`
     + ringkasan per kategori).
   - Subagent B: menulis `tools/capture_plain_app.py` sesuai spesifikasi (satu build
     dengan `PREVIEW_ALL`, id layout dibaca dari `adb logcat`, screencap ke
     `preview/plain/<id>.png`, plus `index.json`).
   - Kamu (main): `PREVIEW_LOCALE` + `PREVIEW_ALL` di
     `lib/features/preview/preview_screen.dart` dan pass-through define di
     `tools/preview_supervisor.sh`.
   Batasi tiap subagent ke file-nya sendiri; jangan beri mereka akses device atau
   `assets/templates/templates.json`. Setelah ketiganya selesai: jalankan capture
   100 layout (satu build, ±10 menit), lalu audit baseline dan simpan CSV-nya.
3. FASE 2 (kerjakan sendiri, jangan didelegasikan — menyentuh renderer):
   bulan per locale + hapus `padLeft('0')` di `CaptionDef.resolve`,
   `test/caption_resolve_test.dart`, verifikasi caption di device (Δ bbox ≤5 design,
   tanpa nol di depan, `id` → `1 DES 2026`).
4. FASE 3 (kerjakan sendiri): radius/warna/kanvas plain dari hasil audit; ganti
   konstanta hanya kalau pengukuran memang berbeda; ulangi audit sampai kriteria
   fase 4 terpenuhi.
5. FASE 4: jalankan seluruh perintah verifikasi di dokumen (plain_audit, parity_audit,
   analyze, test caption), reset device, lalu commit terakhir.
6. Penutup: perbarui `docs/PLAIN_PARITY_PLAN.md` dengan status tiap fase, angka
   audit akhir, sisa `approximate` (harus `collage_pile_3` saja kecuali kamu punya
   bukti baru), dan daftar sha commit. Commit dokumen itu.

KRITERIA SELESAI (baru boleh berhenti)
- 100 layout plain: geometri |Δ| ≤5 design, warna fill/plus exact, radius ≤2,
  caption benar mengikuti locale (bbox ≤5 design).
- `parity_audit` skin tema identik baseline `ed9d67e` (`themeSlots` tidak berubah).
- `flutter analyze --no-pub` bersih; test caption lulus.
- Semua fase ter-commit; working tree bersih kecuali `graphify-out/`.
- Device kembali ke `wm size`/`density` fisik (480x1080 / 180).
Laporkan hasil akhir singkat: sha commit per fase, angka audit, dan sisa batasan.
