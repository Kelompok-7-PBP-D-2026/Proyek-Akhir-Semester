# AI Disclosure: Modul 2 (Donasi Makanan)

**Penanggung jawab:** Rindu Maharani Nadhirah

[Kembali ke README tim](../../README.md#ai-disclosure)

Pengembangan halaman Flutter Donasi dan endpoint Django REST Framework pada
repository PTS memakai **OpenAI Codex**. Bantuan mencakup perencanaan, draft kode,
revisi, debugging, pengujian, dan penjelasan alur kode. Beberapa pekerjaan bersama
juga dikerjakan melalui sesi yang sama atas arahan saya. Catatan ini menjelaskan
penggunaan tersebut dan tidak mewakili penggunaan AI anggota lain.

## Alat yang dipakai

| Alat | Dipakai untuk |
| --- | --- |
| OpenAI Codex | Membaca kode dan ketentuan tugas, menyusun serta merevisi kode Flutter/DRF, menjalankan pemeriksaan, menelusuri masalah, menyiapkan dokumentasi dan commit sesuai instruksi. |
| Konektor Figma/MCP melalui Codex | Membaca frame dan spesifikasi desain ketika akses tersedia. Screenshot dan revisi pengguna menjadi acuan tambahan. |
| Terminal dan Android SDK melalui Codex | Menjalankan Flutter/Django, mengoperasikan emulator melalui ADB, memeriksa respons PWS, serta memverifikasi build APK dan sertifikatnya. |

## Tujuan penggunaan

- Menerjemahkan deskripsi tugas dan rubrik menjadi rencana pengerjaan bertahap.
- Membantu implementasi serializer, endpoint, validasi, dan pembatasan pemilik pada backend Donasi.
- Membantu implementasi model JSON, service HTTP, controller daftar, cache, form, detail, pencarian, filter, serta widget Flutter.
- Memperbaiki tampilan berdasarkan referensi desain dan umpan balik setelah aplikasi dicoba.
- Menyiapkan unit/widget test dan pemeriksaan transaksi ke PWS dari emulator.
- Menambahkan komentar dan penjelasan alur untuk persiapan live coding.
- Membantu pekerjaan bersama yang diminta: landing, beranda, navigasi berdasarkan role, integrasi service anggota, workflow APK, dan dokumentasi.

## Strategi prompt

Instruksi dimulai dari tujuan fitur, konteks repository, rubrik, dan tutorial kelas.
Aturan kerja disimpan dalam catatan lokal yang tidak ikut dipublikasikan:

- Fokus pada Donasi; file modul anggota lain boleh dibaca untuk memahami integrasi, tetapi tidak diubah tanpa arahan.
- Data berasal dari endpoint DRF pada Django PTS; jangan menambahkan data buatan atau fallback sementara untuk menyamarkan kontrak API yang belum sesuai.
- Cocokkan halaman dengan Figma, termasuk font, warna, posisi tombol, ilustrasi, serta perilaku layar sempit dan keyboard. Laporkan bila akses desain tidak tersedia.
- Pakai sesi login bersama dan koordinasikan ketergantungan dengan PIC terkait.
- Buat commit dengan Conventional Commits setelah diminta; push kode tetap saya lakukan sendiri.

Prompt dilanjutkan dengan koreksi konkret setelah saya melihat hasil, misalnya
tombol tertutup, informasi donor belum muncul, atau teks dialog belum sesuai.
Sebagian kode dan perbaikan ditulis serta diuji langsung oleh Codex; bukan seluruh
baris kode ditulis manual oleh saya. Saya memberi arahan dan meminta revisi,
sedangkan hasil bantuan juga diperiksa melalui tes, render, dan transaksi server.

## Contoh penerapan

Contoh prompt berikut diringkas dari permintaan sebenarnya, bukan kutipan persis.

| Tujuan | Contoh prompt | Hasil bantuan AI | Peninjauan dan koreksi |
| --- | --- | --- | --- |
| Perencanaan | Pahami rubrik nilai 4 dan bagi pekerjaan Donasi menjadi beberapa sesi dengan commit yang masuk akal. | Rencana kerja, ketergantungan, dan usulan commit/PR. | Saya membatasi cakupan pada modul sendiri dan meminta ketergantungan tim dicatat. |
| API | Lengkapi endpoint Donasi agar total porsi, porsi diklaim, dan informasi donor tersedia di detail. | Perubahan serializer/endpoint dan pemetaan JSON di Flutter. | Field dicocokkan dengan backend dan respons PWS; informasi yang belum tersedia tidak diganti angka buatan. |
| Keamanan | Pastikan perubahan dan penghapusan hanya bisa dilakukan donor pemilik. | Pemeriksaan permission serta pengujian akun berbeda. | PATCH dan DELETE dari donor lain diperiksa menghasilkan HTTP 403; data tetap ada. |
| Desain | Sesuaikan Donasi dengan Figma, termasuk posisi tombol, informasi detail, dan dialog hapus. | Revisi widget daftar, form, detail, dan modal konfirmasi. | Saya menunjukkan ketidaksesuaian melalui screenshot; Codex melakukan revisi dan pemeriksaan render/emulator. |
| Integrasi Klaim | Tombol Klaim penerima langsung menuju halaman form Klaim milik teman. | Navigasi dari kartu ke `KlaimFormScreen` yang sudah tersedia. | Diuji melalui UI emulator sampai klaim berhasil dikirim; source modul Klaim tidak diubah. |
| Penghapusan terkait | Ketika donasi dihapus, klaim terkait ikut dihapus dan jumlah klaim aktif muncul pada peringatan. | Penanganan penghapusan atomik di backend Donasi dan konfirmasi Flutter. | Batal diperiksa mempertahankan data; konfirmasi hapus menghasilkan HTTP 404 untuk donasi dan klaim uji. |
| Validasi stok | Bedakan nilai negatif, nilai di atas maksimum, dan edit stok menjadi 0 sebagai Habis. | Validasi form dan pesan sesuai kasus, dengan backend tetap memvalidasi transaksi. | Nilai negatif dan edit stok 0 dicoba di emulator; perubahan status dicocokkan dengan PWS. |
| Offline | Daftar tetap bisa dibaca saat koneksi gagal, tetapi tampilkan bahwa datanya tersimpan. | Cache daftar terakhir dan pesan peringatan. | Koneksi emulator diputus lalu dipulihkan; refresh mengembalikan data terbaru. |
| Pemahaman kode | Tambahkan penjelasan fungsi file dan blok kode untuk latihan alur/live coding. | Komentar file dan blok penting serta panduan belajar lokal. | Saya meminta penjelasan state, request, JSON, validasi, dan perbedaan tanggung jawab UI/backend. |

## Keterbatasan dan perbaikan

- **Asumsi respons API sempat tidak sesuai.** Penanganan dua bentuk respons pernah ditambahkan. Saya meminta tidak memakai fallback sementara; kontrak kemudian diselaraskan dengan endpoint DRF yang digunakan. Keberhasilan parsing harus dibuktikan terhadap respons backend, bukan hanya mock.
- **Hasil UI perlu beberapa revisi.** Posisi tombol, font, informasi detail, dan ilustrasi sempat berbeda dari acuan. Saya mengirim koreksi dan screenshot; layout diperbaiki dengan bantuan Codex. Akses Figma terbaru sempat ditolak, sehingga perbandingan penuh terhadap file tersebut tidak diklaim selesai.
- **Kepemilikan data tidak cukup dijaga oleh tombol.** Backend tetap memeriksa akun dan pemilik. Pengujian terpisah memastikan donor lain tidak dapat menulis atau menghapus donasi.
- **Klaim menyimpan ID donasi tanpa foreign key.** Karena itu, penghapusan donasi tidak dapat diasumsikan otomatis menghapus klaim. Backend Donasi menambahkan penanganan terkait, kemudian diuji lewat respons server dan UI.
- **Integrasi bergantung pada anggota lain.** Login menggunakan sesi bersama dari PIC Profil; form Klaim memakai implementasi PIC Klaim. Angka Dampak baru dapat dihubungkan untuk semua role setelah PIC Laporan menyediakan endpoint agregat yang sesuai. Koordinasi dilakukan melalui saya.
- **Emulator juga memiliki keterbatasan lingkungan.** Startup sempat memunculkan dialog System UI/aplikasi tidak merespons saat mesin terbebani. Emulator audit diulang dengan konfigurasi yang sebelumnya berhasil dan proses build yang selesai dihentikan. Hasil ini bukan pengukuran performa HP fisik.

## Pekerjaan bersama yang turut dibantu

Atas permintaan saya, Codex membantu landing, navigasi dan ringkasan beranda, serta
konfigurasi rilis. Contoh koreksi yang dilakukan adalah skala ilustrasi landing
agar karakter kiri tidak terpotong, penggunaan endpoint ringkasan tahunan sebagai
pengganti penjumlahan snapshot laporan, dan penanganan request gagal sebelum kartu
di bawah layar dibangun. Perubahan ringkasan backend dan modul Laporan berasal
dari PIC Laporan; integrasi membaca service tersebut.

Workflow GitHub Actions memeriksa analyze/test pada PR, membuat APK signed pada
`main` atau pemicu manual, dan mendukung publikasi melalui tag versi. Rilis pertama
memakai artifact Actions dari commit hasil merge. Sertifikat, versi, commit asal,
checksum, dan unduhan publik diperiksa. Keystore dan nilai Secrets tidak disimpan
dalam repository.

## Pengecekan

Pemeriksaan yang dijalankan meliputi:

```sh
flutter analyze
flutter test
```

Untuk backend Donasi di repository Django:

```sh
python manage.py test donasi
```

Pada pemeriksaan 9 Desember 2026 sebelum rilis **v1.0.0**, suite Flutter mencatat
**213 tes berhasil dan 1 dilewati**, serta `flutter analyze` bersih. Angka tersebut
adalah hasil seluruh aplikasi, bukan jumlah tes Donasi saja. Source aplikasi yang
dinilai pada rilis berasal dari commit `58200af`.

Uji emulator terhadap PWS mencakup login donor/penerima, buat dan edit Donasi,
detail porsi/donor, stok 0 menjadi Habis, pencarian, klaim melalui form anggota,
penolakan donor lain melalui API, pembatalan dialog hapus, penghapusan donasi
beserta klaimnya, dan cache offline. Data transaksi uji dibersihkan sesudahnya.

**Batas pemeriksaan:** unggah foto, penyelesaian pengambilan dengan kode, serta
login admin/ekspor Laporan belum diuji langsung pada sesi emulator terakhir.
Pengujian tersebut juga belum dilakukan pada HP fisik. Kelulusan tes dan build
tidak dianggap membuktikan seluruh fitur bebas masalah.

Referensi hasil build dan distribusi:
[GitHub Actions](https://github.com/Kelompok-7-PBP-D-2026/Proyek-Akhir-Semester/actions/runs/48288483972),
[Release v1.0.0](https://github.com/Kelompok-7-PBP-D-2026/Proyek-Akhir-Semester/releases/tag/v1.0.0).
