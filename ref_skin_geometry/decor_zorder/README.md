# Skin decoration z-order — original app, real device

Capture dari app original `com.anggastudio.jembooth` **v1.2.6** (versionCode 25,
targetSdk 36) di device fisik `3810b0e` (Xiaomi onyx, 1280x2772), 2026-12-02.

## Temuan

Dekorasi skin digambar **di atas** jendela foto, bukan di bawahnya:

- `editor_merry_christmas.png` — layout `strip_classic_3`, skin `merry_christmas`,
  3 foto. Bauble merah (kiri, sekitar 1/3 tinggi) dan holly (kanan tengah) jatuh
  tepat di garis frame cream.
- `decor_over_frame_zoom.png` — potongan 520x600 px di sekitar bauble: bauble
  menutupi frame slot 1 dan sudut kiri-atas slot 2. Frame-nya tetap utuh di
  bawah dekorasi; tidak ada clipping dekorasi ke area jendela.

Ini menutup pertanyaan z-order untuk kelas dekorasi skin: dekorasi boleh dan
memang menimpa frame. Perilaku `_SlotBandPainter` + layer dekorasi di atas slot
(`TemplateLayers` / `StickerLayer` setelah loop slot) konsisten dengan original.

## Catatan penting: skin legacy ber-sticker tidak bisa diambil

Versi 1.2.6 masih mengirim 16 skin `skins.json` (data identik dengan repo ini:
`plain soft_dots notebook seoul_pastel cherry_picnic film y2k_sparkle
midnight_stars candy_stripe confetti_party cream_paper mint_garden halloween
kawung mega_mendung jack_o_lantern`), tetapi **picker `Bingkai` hanya
menampilkan `Plain` + 77 skin themed** (`skins/themes.json`); tidak satu pun skin
themed punya key `stickers` (`jq '[.skins[]|select(has("stickers"))]|length'` →
0). Jadi urutan `stickers` (bentuk heart/star/cloud) tidak bisa diukur dari UI
ini.

Percobaan capture lain yang gagal (dicatat supaya tidak diulang):

- impor foto di Waydroid: `openTypedAssetFile` → `FileNotFoundException`
  (media provider menyamarkan penolakan izin; app tidak deklarasi
  `READ_MEDIA_IMAGES`), crash, tab `Layout`/`Bingkai` terkunci.
- "Photo booth": tidak bereaksi di Waydroid (tanpa kamera).
- app bukan share target (`dumpsys package` tanpa intent-filter SEND/VIEW).
- tanpa root dan tanpa `/sdcard/Android/data/com.anggastudio.jembooth/`, jadi
  project dengan skin pilihan tidak bisa diinjeksi.
