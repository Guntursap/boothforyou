# Audit: Happy Thanksgiving di SEMUA layout (app asli vs app ini)

Capture ulang, tanpa menebak. Semua screenshot 480×1080 di WayDroid.

- `ref_thanksgiving/` — dari app asli `com.anggastudio.jembooth`.
- `audit_thanksgiving/` — dari app ini `com.boothforyou.app`.
- `compare_<kategori>_<n>.png` — lembar sanding (kiri asli, kanan app ini).

Identitas app tiap file diverifikasi otomatis lewat bentuk tombol Back
(asli = chevron, app ini = panah di lingkaran `#1F1F1F`) dan skin
diverifikasi lewat tutupan maroon. Hasil: 0 file salah app, 0 file tanpa skin.

## Cakupan: 100/100 layout, dua sisi

| Kategori | Layout | Ref | App ini |
|---|---|---|---|
| strip | 23 | ✅ | ✅ |
| grid | 28 | ✅ | ✅ |
| single | 12 | ✅ | ✅ |
| polaroid | 10 | ✅ | ✅ |
| collage | 11 | ✅ | ✅ |
| story | 16 | ✅ | ✅ |
| **total** | **100** | **100** | **100** |

Tidak dapat di-capture dari UI mana pun (tidak ada chip kategori di
picker asli MAUPUN app ini, hanya ada di JSON `templates.json`):
`happy_halloween`, `polka_day`, `dear_diary`, `little_moments`
(1 halloween + 3 photobox). Kedua app memperlakukan sama, jadi tidak
ada layout yang "tertinggal" di satu sisi saja.

## Bug kode yang ditemukan & diperbaiki sesi ini

`lib/widgets/template_canvas.dart`, cabang slot non-authored:

1. **Skala per-sumbu memakai lebar desain skin.** `sw = s.w * (canvasW/600)`
   → di kanvas 1350 (polaroid) slot melebar 2.25×, keluar kanvas dan
   menyatu (Mini Pair tampak 1 slot); di 1800 (landscape strip) melebar 3×.
   **Fix:** slot tetap di satuan layout sendiri (`sx = s.x`, `sw = s.w`);
   hanya band vertikal yang dipadatkan.
2. **Slot bulat jadi gepeng.** Pemadatan vertikal mengubah lingkaran jadi
   pil (Collage Ring, Bubble Strip/Duo/Four). **Fix:** slot yang
   `cornerRadius*2 >= min(w,h)` dirapatkan jadi persegi `min(sw, sh)`
   di sekitar titik tengahnya → lingkaran tetap lingkaran.

## Selisih yang masih ada (bukan struktural)

- Tinggi area slot app ini sedikit lebih pendek (footer 285×dyy
  dicadangkan penuh), jadi ada ruang ekstra di bawah pill tanggal.
- Kalkun & pill kadang 1–2% lebih rendah dari aslinya.
- Tata letak, jumlah slot, bentuk lingkaran/rotasi, dan seluruh dekor
  (header, pie, maple, kalkun, sparkle) sudah sama.
