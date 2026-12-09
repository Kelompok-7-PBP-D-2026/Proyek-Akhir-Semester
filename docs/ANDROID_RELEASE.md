# Build dan release APK MBG Mobile

Workflow `.github/workflows/android-release.yml` mengikuti alur Tutorial 10:
pemeriksaan `flutter analyze` dan `flutter test`, lalu build APK release setelah
pemeriksaan berhasil. Flutter dipin ke `3.47.9`, sesuai versi yang digunakan proyek.
Tujuan API sudah menunjuk ke HTTPS PWS melalui `ApiConfig.activeUrl`.

## Perilaku workflow

| Pemicu | Hasil |
| --- | --- |
| PR menuju `main` | Analyze dan test; tidak mengakses kunci release. |
| Push/merge ke `main` | Analyze, test, lalu APK release bertanda tangan sebagai artifact. |
| Actions → Android CI and Release → Run workflow | Build APK dari branch yang dipilih. |
| Push tag seperti `v1.0.0` | Build APK lalu unggah ke GitHub Releases dengan tag tersebut. |

Artifact bernama `mbg-android-release-<nomor run>` berisi `MBG-Mobile.apk`,
`SHA256SUMS.txt`, dan `BUILD-INFO.txt`. Artifact disimpan 30 hari. GitHub Releases
menyediakan unduhan untuk pengumpulan; link README diarahkan ke release final
setelah release pertama benar-benar berhasil diterbitkan.

GitHub Actions tidak memperbarui file APK lama atau instalasi HP secara otomatis.
Perubahan kode membutuhkan build baru; unduh dan pasang APK baru untuk update.

## Setup sekali oleh PIC repository

1. Buka repository **Proyek-Akhir-Semester** di GitHub.
2. Pilih **Settings → Secrets and variables → Actions → New repository secret**.
3. Tambahkan empat secret berikut. Nilainya berasal dari keystore release kelompok,
   bukan password akun GitHub atau PWS.

| Nama secret | Isi |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | Isi file keystore JKS yang diubah menjadi Base64. |
| `ANDROID_KEYSTORE_PASSWORD` | Password keystore tersebut. |
| `ANDROID_KEY_ALIAS` | Alias key di keystore. |
| `ANDROID_KEY_PASSWORD` | Password private key tersebut. |

Keystore, password, dan salinan secret disimpan di luar repository oleh PIC
rilis. Gunakan keystore kelompok yang sudah tersedia; jangan membuat kunci baru
untuk setiap build. Base64 adalah encoding, bukan enkripsi. Jangan memasukkan
keystore atau nilainya ke commit, README, screenshot, atau pesan grup.

Jika organisasi meminta persetujuan administrator untuk menjalankan Actions atau
menggunakan action pihak ketiga, minta pemilik organisasi mengizinkan action yang
tercantum di workflow. Tidak perlu menambahkan personal access token: job release
menggunakan `GITHUB_TOKEN` otomatis dengan izin `contents: write` hanya di job itu.

## Menjalankan build pertama

1. Tambahkan secret dahulu.
2. Push branch konfigurasi dan review/merge PR ke `main`.
3. Buka **Actions → Android CI and Release** dan tunggu `check` serta `build_apk`
   berhasil. APK baru tersedia jika kedua job tersebut sukses.
4. Di halaman run, unduh artifact APK, ekstrak ZIP, lalu instal `MBG-Mobile.apk`
   pada Android. Periksa logo MBG dan nama launcher **MBG**.
5. Tes login donor/penerima/admin, navigasi, fitur tiap modul, serta integrasi PWS
   dari APK itu sendiri. Keberhasilan unit/widget test belum membuktikan alur
   jaringan di perangkat Android.

## Menerbitkan APK yang sudah diuji

PIC menjalankan perintah ini sendiri setelah memastikan `main` berisi kode final:

```powershell
git switch main
git pull --ff-only origin main
git tag v1.0.0
git push origin v1.0.0
```

Push tag memicu build baru dan job `publish_release`. Job tersebut mengunggah APK
hasil build tag itu ke GitHub Releases; tunggu sampai semua job hijau sebelum
menggunakan tautannya. Cocokkan commit di `BUILD-INFO.txt` dengan kode yang dinilai.

Link APK setelah release pertama berhasil:

```text
https://github.com/Kelompok-7-PBP-D-2026/Proyek-Akhir-Semester/releases/latest/download/MBG-Mobile.apk
```

Workflow tidak menimpa aset release yang sudah diterbitkan ketika sebuah run
diulang. Untuk perubahan setelah release, gunakan tag baru, misalnya `v1.0.1`.
Nama versi APK mengikuti tag tersebut; `versionCode` memakai `1000 + nomor run workflow`
yang meningkat, sehingga build CI pertama melampaui APK uji lokal bernomor kecil.
Perbarui `version` di `pubspec.yaml` juga agar versi pengembangan
dan build tanpa tag tetap konsisten dengan versi terakhir.

## Kunci dan identitas saat update

Pertahankan `applicationId = com.kelompok7.mbg_mobile` dan keystore yang sama
untuk versi berikutnya. Simpan backup keystore dan password pada PIC yang
disepakati; jangan membuat ulang kunci pada setiap release. APK debug lama yang
ditandatangani debug key berbeda perlu dihapus sebelum instalasi release pertama.
Setelah memakai release key ini, versi release berikutnya dapat memperbarui app
yang sama tanpa mengganti identitasnya.

Untuk build lokal, konfigurasi Gradle membaca `android/key.properties` yang
diabaikan Git. File itu berisi `storeFile`, `storePassword`, `keyAlias`, dan
`keyPassword`; `storeFile` dapat berupa path absolut ke keystore lokal.

```powershell
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter build apk --release --build-number=1000
```

Contoh nomor `1000` di atas untuk uji lokal sebelum rilis CI pertama. Pada build
berikutnya, gunakan nomor yang lebih besar daripada APK terpasang.

APK berada di `build/app/outputs/flutter-apk/app-release.apk`. Build release tanpa
keystore sengaja dihentikan supaya tidak menghasilkan APK dengan debug key yang
berbeda-beda. Mode debug tetap bisa dijalankan tanpa konfigurasi release.

## Memperbarui logo

Logo launcher berasal dari `assets/donasi/logo.png`. Jika logo berubah, jalankan:

```powershell
dart run flutter_launcher_icons
```

Commit hasil ikon Android dan file konfigurasi; tidak perlu menjalankan generator
ikon pada setiap build CI.

## Checklist pengumpulan final

- Semua modul, integrasi beranda, dan perbaikan tim sudah masuk ke commit final.
- `flutter analyze` dan `flutter test` berhasil untuk commit tersebut.
- Actions menghasilkan APK signed; logo dan nama aplikasi memakai identitas MBG.
- APK hasil release diuji pada Android dengan tiga role, bukan hanya di Chrome.
- Transaksi di APK tercermin pada situs PWS; hak akses dan kasus gagal diperiksa.
- GitHub Release dapat diunduh dan APK yang dilampirkan sesuai build/commit final.
- README mencantumkan tautan unduh APK; video promosi ditautkan jika mengambil bonus.
- PIC mengirimkan pengumpulan melalui kanal kelas yang diminta sebelum tenggat.

Perubahan kode sesudah uji APK memerlukan build dan pemeriksaan ulang yang relevan.
APK yang hanya tersimpan pada laptop belum merupakan GitHub Release.
