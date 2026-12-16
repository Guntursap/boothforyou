# Deploy & rilis update Android

Panduan untuk agent/user saat merilis versi baru BoothForYou. Fitur self-update
Android membaca GitHub Releases repo `Guntursap/boothforyou` (lihat
`.env` `APP_UPDATE_REPO`, kode di `lib/core/update/` dan
`android/app/src/main/kotlin/com/boothforyou/app/AppUpdateInstaller.kt`).

## Prasyarat (sekali per mesin)

- Keystore release di `~/.keys/boothforyou-upload.jks` dan
  `android/key.properties` (`storeFile`, `storePassword`, `keyAlias`,
  `keyPassword`). Keduanya gitignored — **jangan commit**; backup terpisah.
  Tanpa `key.properties`, build pakai debug key dan update ditolak HP yang
  terpasang build release (signer beda).
- `.env` berisi `APP_UPDATE_REPO=Guntursap/boothforyou` (repo public; kosong =
  fitur update mati). `.env` gitignored.
- GitHub CLI `gh` terautentikasi (`gh auth status`) **atau** token di env
  `GH_TOKEN` (scope `repo`; jangan pernah ditulis ke repo). Alternatif tanpa
  auth: upload release manual di web GitHub.
- HP/emulator uji: app terpasang dengan keystore yang sama.

## Langkah rilis

1. Pastikan perubahan sudah di-commit dan dites (`flutter analyze lib test`,
   test yang menyentuh perubahan). Jangan commit `android/key.properties`,
   `*.jks`, `.env`.
2. Naikkan `version` di `pubspec.yaml`: `version: X.Y.Z+B`.
   - `B` = versionCode Android. **Wajib naik** dan tidak boleh lebih rendah dari
     versi terpasang (app menolak tawaran bila `build` turun).
   - Format wajib `major.minor.patch+build`; tag rilis memakai
     `v<version>` persis (`vX.Y.Z+B`).
3. Build release:
   ```sh
   flutter build apk --release
   ```
4. (Opsional) verifikasi signer APK:
   ```sh
   apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk
   # HARUS: CN=BoothForYou (bukan Android Debug)
   ```
5. Publish GitHub Release (harus **public**, bukan draft, bukan prerelease):
   ```sh
   gh release create "vX.Y.Z+B" build/app/outputs/flutter-apk/app-release.apk \
     --title "X.Y.Z" --notes "Catatan rilis teks biasa"
   ```
   Tanpa `gh`: buka
   `https://github.com/Guntursap/boothforyou/releases/new`, isi tag
   `vX.Y.Z+B`, title, body (tampil di sheet update, teks biasa), attach APK,
   publish.
6. Verifikasi asset & digest (GitHub mengisi `digest` otomatis untuk upload
   baru):
   ```sh
   sha256sum build/app/outputs/flutter-apk/app-release.apk
   curl -s 'https://api.github.com/repos/Guntursap/boothforyou/releases?per_page=1' \
     | jq -r '.[0].tag_name, .[0].draft, .[0].prerelease, .[0].assets[0].name, .[0].assets[0].digest'
   ```
   - `digest` harus `sha256:<64 hex>` sama dengan `sha256sum`.
   - Asset harus berakhiran `.apk`, URL `https://github.com/...`, ukuran
     `0 < size <= 1 GiB`. Kalau `digest` null (upload lama), hapus asset lalu
     upload ulang.
7. Uji di HP bila tersedia: app versi lama → sheet update muncul saat start
   (sekali per proses); `Lewati versi ini` menghentikan tawaran otomatis;
   Settings → `Perbarui aplikasi` cek manual tetap menawarkan; `Perbarui` →
   unduh + verifikasi SHA-256 → izin "Install unknown apps" → konfirmasi
   installer Android. Setelah terpasang, Settings menampilkan versi baru dan
   cek manual → "Sudah versi terbaru".

## Aturan yang tidak boleh dilanggar

- Jangan ganti keystore setelah distribusi. Pindah signer = user harus
  uninstall (data hilang). Update hanya diterima bila signer APK baru beririsan
  dengan signer terpasang.
- Jangan commit `android/key.properties`, file `.jks`, atau `.env`.
- Jangan rilis sebagai draft/prerelease; app mengabaikannya.
- Jangan ganti format tag (harus `vX.Y.Z+B`); repo private/404/token = dianggap
  tidak ada update (app tidak membundel token API).
- Jangan turunkan atau mengulang versionCode; jangan menurunkan aturan
  verifikasi (checksum, signer, package, versionCode, konfirmasi Android).
- `APP_UPDATE_REPO` hanya dibaca dari `.env` saat build; mengubahnya di repo
  tanpa rebuild APK tidak berpengaruh.

## Debug UI tanpa GitHub

Hook debug opt-in (tidak aktif saat define kosong): `--dart-define=UPDATE_DEBUG=<spec>`
mengganti controller update dengan state/transisi palsu tanpa network, repo, atau
tag rilis. Nilai: `found`, `downloading`, `ready`, `installing`, `installed`,
`checking`, `upToDate`, `idle`, `failed:<error>` (mis. `failed:permissionDenied`,
`failed:checksum`). Buka lewat Settings → `Perbarui aplikasi`.

```sh
flutter run --dart-define=UPDATE_DEBUG=found
```

Spec `found`/`failed`/`downloading`/`ready`/`installing`/`installed` membuka
halaman update otomatis di Home seperti update asli; `checking`/`upToDate`/`idle` dibuka
manual dari Settings → `Perbarui aplikasi`. Tap `Perbarui` meniru unduh 2 detik
lalu pasang 1 detik; `Coba lagi` dari `failed` kembali ke `found`. Lihat
`lib/core/update/update_debug.dart`.

## Troubleshooting

- Sheet tidak muncul saat start: cek repo public, release bukan draft/pre, tag
  `vX.Y.Z+B` lebih baru, `digest` terisi, dan versi HP memang lebih lama.
- Update gagal `PermissionDenied`: beri izin "Install unknown apps" untuk
  BoothForYou di pengaturan Android, lalu `Coba lagi`.
- Gagal jaringan di tengah unduh: `Coba lagi` melanjutkan dari `update.part`
  (resume Range), tidak mengunduh dari nol.
- Play Protect muncul saat konfirmasi: pilih scan bila ingin lanjut, atau
  `Instal tanpa memindai`.
