# MBG Mobile — Proyek Akhir Semester

Aplikasi mobile (Flutter) dari **MBG**, situs web penyaluran makanan siap saji surplus
untuk program Makan Bergizi Gratis yang dibangun di Proyek Tengah Semester. Aplikasi
ini mengambil dan mengirim data melalui web service Django REST Framework yang
dibangun di situs web Django PTS, dan data tetap tersimpan di situs web tersebut.

![MBG Mobile](assets/Thumbnail.png)

## Anggota Kelompok

| Nama | NPM |
| --- | --- |
| Joshua Imanuel Setiawan | 2506656854 |
| Kireina Naura Alifa | 2506590006 |
| Immanuel Marvin Pandjaitan | 2506623881 |
| Fikri Okto Setiadi | 2506621655 |
| Rindu Maharani Nadhirah | 2506587131 |

## Deskripsi Aplikasi

**MBG Mobile** adalah versi mobile dari situs web MBG. Aplikasi ini menyambungkan
donor makanan (panitia acara, kantin, katering) dengan penerima (mahasiswa) agar
makanan surplus tidak terbuang: donor mengunggah donasi makanan, penerima mengklaim
dan mereservasi, pengambilan dilakukan di titik venue kampus, dan admin memantau
dampaknya lewat laporan bulanan yang siap dipakai untuk SDG 2 dan SDG 12.

## Modul dan Pembagian Kerja

Pembagian modul sama dengan Proyek Tengah Semester — setiap anggota melanjutkan
modul yang sama, dalam bentuk halaman-halaman Flutter yang terhubung ke endpoint
Django REST Framework milik modul tersebut.

| No | Modul | Deskripsi | PIC |
| --- | --- | --- | --- |
| 1 | Profil Pengguna | Halaman profil donor (panitia acara, kantin, katering) dan profil penerima (mahasiswa): melengkapi data saat registrasi, melihat dan mengedit profil sendiri, serta filter daftar donor berdasarkan jenis donor. | Fikri Okto Setiadi |
| 2 | Donasi Makanan | Halaman daftar dan detail item makanan surplus: donor dapat membuat, melihat, mengedit, dan menghapus donasi, serta memfilter donasi berdasarkan lokasi dan waktu. | Rindu Maharani Nadhirah |
| 3 | Klaim dan Reservasi | Halaman klaim yang berelasi dengan item makanan dan penerima: penerima membuat klaim, melihat status klaim, dan membatalkannya; donor dapat menghapus klaim yang tidak diambil. | Kireina Naura Alifa |
| 4 | Venue dan Lokasi | Halaman titik pengambilan berisi nama gedung, fakultas, koordinat, dan deskripsi akses: admin dan donor mengelola venue, dengan peta dan jarak ke lokasi pengguna. | Immanuel Marvin Pandjaitan |
| 5 | Laporan Dampak | Halaman laporan berisi periode, total makanan tersalurkan, dan jumlah donor serta penerima yang terlibat: admin membuat laporan dari agregasi data klaim, mengedit, menghapus, dan mengunduhnya. | Joshua Imanuel Setiawan |

## Peran / Aktor Pengguna

| Aktor | Deskripsi |
| --- | --- |
| Donor | Panitia acara, kantin, atau katering yang mengunggah dan mengelola donasi makanan serta venue pengambilan. |
| Penerima | Mahasiswa yang melihat daftar donasi, membuat klaim/reservasi, dan melengkapi profilnya. |
| Admin | Pengelola sistem yang memantau donasi dan klaim, mengelola venue, serta menyusun laporan dampak. |

## Alur Integrasi Aplikasi Mobile dan Situs Web (PWS)

1. Situs web Django dari Proyek Tengah Semester tetap menjadi sumber data tunggal —
   database (PostgreSQL di PWS) dan seluruh logika bisnis berada di sana.
2. Di dalam proyek Django tersebut, ditambahkan **Django REST Framework**:
   setiap modul memiliki **serializer** dan **view/viewset** sendiri, lalu di-daftarkan
   sebagai endpoint di `urls.py`.
3. Aplikasi Flutter memanggil endpoint tersebut secara **asinkron** (`http` /
   `async-await`) melalui HTTP request ke web service di PWS.
4. Respons JSON dari web service di-*decode* ke model Dart, lalu ditampilkan di
   halaman-halaman Flutter; aksi pengguna (buat/edit/hapus) dikirim kembali sebagai
   request `POST`/`PATCH`/`DELETE` ke endpoint modul terkait.
5. Autentikasi sesi/cookie dari situs web dipakai juga oleh aplikasi, sehingga hak
   akses per aktor (donor/penerima/admin) konsisten antara web dan mobile.

## Desain Figma

https://www.figma.com/design/TuznX07cfhrPFHwPTljmk3/PBP-D7---Mobile--Final-?node-id=0-1&t=kAT4WKPcU9faQydN-1

Pratinjau landing mobile dari hasil render widget Flutter:

<img src="docs/images/landing-mobile.png" alt="Landing MBG Mobile dengan tombol Daftar dan Masuk" width="280">

## Tautan APK

**[Unduh APK MBG Mobile v1.0.0](https://github.com/Kelompok-7-PBP-D-2026/Proyek-Akhir-Semester/releases/download/v1.0.0/MBG-Mobile.apk)**

[Halaman release](https://github.com/Kelompok-7-PBP-D-2026/Proyek-Akhir-Semester/releases/tag/v1.0.0)
memuat APK, checksum SHA-256, dan informasi build. Versi APK **1.0.0+1002**,
minimum **Android 7.0 (API 24)**, dibangun melalui
[GitHub Actions](https://github.com/Kelompok-7-PBP-D-2026/Proyek-Akhir-Semester/actions/runs/48288483972)
dari commit `58200af`.

Alur build, konfigurasi signing, dan pembaruan versi tersedia di
[panduan rilis Android](docs/ANDROID_RELEASE.md). Artifact Actions untuk pengujian
berbeda dari tautan unduh APK pada GitHub Release untuk pengumpulan.

## Menjalankan Aplikasi

Gunakan Flutter **3.47.9** dengan Dart yang disertakannya, Git, serta Android SDK
untuk menjalankan aplikasi di emulator/perangkat Android.

```sh
git clone https://github.com/Kelompok-7-PBP-D-2026/Proyek-Akhir-Semester.git
cd Proyek-Akhir-Semester
flutter pub get --enforce-lockfile
flutter doctor
flutter devices
flutter run
```

Untuk mencoba antarmuka melalui Chrome:

```sh
flutter run -d chrome --web-port=8080
```

Backend sudah mengarah ke [PWS kelompok](https://immanuel-marvin-pts-surplus.pws.cs.ui.ac.id)
melalui `lib/config/api_config.dart`. Backend harus aktif dan perangkat membutuhkan
Internet. Akun donor/penerima dapat dibuat melalui **Daftar**; akun admin disiapkan
pengelola backend dan tidak dibagikan di repository.

Untuk backend lokal, ikuti setup pada
[repository Django PTS](https://github.com/Kelompok-7-PBP-D-2026/Proyek-Tengah-Semester)
dan sesuaikan `ApiConfig.activeUrl`. Emulator Android mengakses server laptop
melalui `http://10.0.2.2:8000`; browser memakai `http://localhost:8000`.

Jika Chrome menampilkan `Failed to fetch`, periksa ketersediaan PWS serta izin
CORS untuk origin **`http://localhost:8080`**, termasuk dukungan credentials.
Jalankan Chrome dengan port di atas agar origin sesuai konfigurasi backend.
HTTP 401/403 menandakan masalah sesi atau izin akun, bukan masalah CORS yang sama.

## Sumber Data

Data operasional berasal dari input pengguna melalui modul Profil, Donasi,
Klaim, Venue, dan Laporan di database Django PWS. Tidak ada dataset makanan
eksternal yang diimpor untuk menampilkan daftar donasi. Peta dan pencarian alamat
menggunakan layanan OpenStreetMap/Nominatim melalui integrasi modul Venue.

## Scoping Aplikasi Mobile

Scope aplikasi mobile mengikuti scope modul Proyek Tengah Semester, disesuaikan
ke bentuk mobile: setiap modul PTS menjadi halaman Flutter yang terhubung ke
endpoint Django REST Framework milik modul tersebut. Database PWS tetap menjadi
sumber data utama. Modul Donasi dapat menyimpan cache daftar terakhir untuk
dibaca saat koneksi gagal; transaksi tulis tetap memerlukan koneksi ke backend.

Fitur per modul:

1. **Profil Pengguna (Fikri)** — halaman profil donor dan profil penerima
   (melengkapi data saat registrasi, melihat dan mengedit profil sendiri),
   serta filter daftar donor berdasarkan jenis donor.
2. **Donasi Makanan (Rindu)** — halaman daftar dan detail item makanan surplus;
   donor membuat, melihat, mengedit, dan menghapus donasi, serta memfilter
   donasi berdasarkan lokasi dan waktu.
3. **Klaim dan Reservasi (Kireina)** — halaman klaim yang berelasi dengan item
   makanan dan penerima; penerima membuat klaim, melihat status klaim, dan
   membatalkannya; donor dapat menghapus klaim yang tidak diambil.
4. **Venue dan Lokasi (Marvin)** — halaman titik pengambilan (nama gedung,
   fakultas, koordinat, deskripsi akses); admin dan donor mengelola venue,
   dengan peta dan jarak ke lokasi pengguna.
5. **Laporan Dampak (Joshua)** — halaman laporan berisi periode, total makanan
   tersalurkan, dan jumlah donor serta penerima yang terlibat; admin membuat,
   mengedit, menghapus, dan mengunduh laporan.

Panel admin Django tetap berada di situs web. Halaman mobile Laporan menyediakan
tautan ekspor PDF/CSV ke backend; aplikasi membuka tautan tersebut di browser.
Sesi browser dapat berbeda dari sesi aplikasi Android, sehingga ekspor dapat
memerlukan login admin di browser tersebut.

## Web Service (Django REST Framework)

Endpoint berada di proyek Django Proyek Tengah Semester (database PostgreSQL di
PWS). Autentikasi memakai sesi web yang sama (cookie-based); endpoint tulis
menuntut login, endpoint baca klaim/laporan/profil hanya untuk pengguna terkait.

| Modul | Endpoint | Akses |
| --- | --- | --- |
| Profil Pengguna | `GET /api/profil-donor/`, `GET /api/profil-penerima/` | login (read-only) |
| Donasi Makanan | `GET/POST /donasi/api/donasi/`; `GET/PATCH/DELETE /donasi/api/donasi/<id>/` | baca publik; buat khusus donor; ubah/hapus hanya donor pemilik; identitas donor dari sesi |
| Klaim dan Reservasi | `/klaim/api/claim/` (penerima), `/klaim/api/incoming/` (donor) | login; data dan aksi dibatasi menurut penerima/donor terkait |
| Venue dan Lokasi | `GET/POST /venue/api/venue/`; `GET/PUT/PATCH/DELETE /venue/api/venue/<id>/` | baca publik; tulis khusus donor/admin; hapus ditolak jika masih ada donasi aktif |
| Laporan Dampak | `GET/POST/PUT/PATCH/DELETE /laporan/api/laporan/`, `POST /laporan/api/laporan/<id>/hitung-ulang/`, `GET /laporan/api/laporan/pratinjau/`, `GET /laporan/api/laporan/ringkasan/`, `GET /laporan/api/laporan/akses/` | khusus admin aktif (`IsAdminAktif`), kecuali agregat `ringkasan/` dan `akses/` untuk pengguna login |

Pembatalan klaim (penerima), verifikasi kode ambil, dan penghapusan klaim
(donor) sudah tersedia di halaman mobile Klaim dan Reservasi. Ekspor PDF/CSV
laporan tetap memakai endpoint web situs PTS (dapat dibuka langsung dari detail
laporan di aplikasi).

Login bersama memakai `GET /api/auth/csrf/`, `POST /api/auth/login/`,
`POST /api/auth/register/`, `GET /api/auth/me/`, dan `POST /api/auth/logout/`.
`AuthSession` meneruskan cookie dan CSRF ke request modul. Menu berdasarkan role
membantu navigasi; pemeriksaan izin tetap dilakukan backend pada setiap request.

## Struktur Kode

```text
lib/
├── main.dart                    # pemulihan sesi dan navigasi berdasarkan role
├── auth/                        # sesi, cookie, dan client HTTP bersama
├── config/api_config.dart       # alamat backend dan endpoint
└── screens/
    ├── home/                    # landing dan ringkasan beranda bersama
    ├── profil/                  # Fikri
    ├── donasi/                  # Nadhirah
    ├── klaim/                   # Kireina
    ├── venue/                   # Marvin
    └── laporan/                 # Joshua
test/                            # unit dan widget test
.github/workflows/               # pemeriksaan otomatis dan build APK
docs/ANDROID_RELEASE.md          # panduan rilis tim
```

Pada Donasi, model menangani JSON, `DonationService` menangani HTTP,
`DonationController` mengatur state daftar melalui Provider/ChangeNotifier,
dan widget halaman menampilkan data serta memproses interaksi pengguna.
Cache hanya membantu membaca daftar; backend tetap menentukan keberhasilan CRUD.

## Pemeriksaan dan Demo

```sh
flutter analyze
flutter test
```

Sebelum mengumpulkan APK final, uji dari **APK yang akan dirilis** dengan akun
donor, penerima, dan admin. Alur demo utama:

1. Donor membuat donasi; data yang sama tampil pada aplikasi dan situs PWS.
2. Penerima memilih makanan, membuat klaim, dan memperoleh kode pengambilan.
3. Donor memverifikasi pengambilan; stok dan status klaim diperbarui.
4. Admin melihat atau menghitung laporan untuk periode pengambilan tersebut.
5. Periksa pembatasan pemilik, input tidak valid, kegagalan koneksi, dan pembatalan
   dialog hapus. Menghapus donasi juga menghapus klaim terkait di backend.

Kelulusan unit/widget test tidak menggantikan pengujian jaringan dari APK final.
Branch fitur memakai Conventional Commits; perubahan digabung melalui PR dan
direview anggota lain sebelum merge.

## AI Disclosure

Pengerjaan Donasi dan perubahan bersama menggunakan **OpenAI Codex** untuk
membantu analisis rubrik, menyusun kode dan pengujian, menjelaskan alur saat
persiapan live coding, serta meninjau integrasi API dan antarmuka.

Strategi prompt mencantumkan batas kepemilikan modul, kontrak API, referensi
Figma/screenshot, kasus gagal, dan pemeriksaan yang harus dilakukan. Perubahan
ditinjau per bagian sebelum dijadikan commit. Catatan ini menjelaskan penggunaan
yang tercatat pada Donasi/area bersama; tidak mengatasnamakan penggunaan AI oleh
PIC modul lain.

Keterbatasan AI dan koreksi selama pengembangan:

| Keterbatasan | Koreksi dan pemeriksaan |
| --- | --- |
| Asumsi format respons dapat berbeda dari API yang benar-benar dideploy. | Cocokkan parsing dengan serializer/endpoint DRF dan uji respons sukses maupun gagal; hindari fallback ke data buatan. |
| Hasil UI awal dapat berbeda dalam font, posisi tombol, atau ilustrasi terpotong. | Bandingkan hasil render dengan Figma/screenshot dan revisi layout; ketika akses Figma tidak tersedia, jelaskan batas verifikasinya. |
| Tampilan tombol tidak menjamin keamanan hak akses. | Periksa izin pemilik di backend dan respons penolakan saat akun lain mencoba mengubah/menghapus data. |
| Menjumlahkan snapshot laporan yang periodenya tumpang tindih menghasilkan angka ganda. | Beranda semua role memakai endpoint ringkasan agregat tahun berjalan, bukan penjumlahan daftar laporan. |
| Tes otomatis tidak membuktikan seluruh perilaku perangkat dan server produksi. | Lakukan pemeriksaan Android/PWS; nyatakan alur yang belum diuji, terutama sesudah perubahan backend atau build APK baru. |

## Video Promosi (Bonus)

Tautan belum ditambahkan. Jika dibuat, satu video memperkenalkan aplikasi mobile
dan situs web MBG, sesuai ketentuan tugas.
