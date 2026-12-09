# AI Disclosure: Modul 1 (Profil Pengguna)

**Penanggung jawab:** Fikri Okto Setiadi

[Kembali ke README tim](../../README.md#ai-disclosure)

Pengembangan modul Profil Pengguna dan fondasi autentikasi bersama menggunakan
bantuan AI melalui **Hermes Agent**. AI digunakan untuk memahami spesifikasi,
merencanakan pekerjaan, menulis dan merevisi kode, menelusuri masalah, serta
membantu pengujian. Saya memberikan arahan, meninjau hasil, dan meminta revisi
ketika hasilnya belum sesuai. Sebagian kode ditulis langsung oleh AI atas
persetujuan saya, sehingga bukan seluruhnya diketik secara manual oleh saya.

## Bentuk penggunaan

1. **Perencanaan dan analisis.** Membaca ketentuan proyek, memeriksa kondisi
   repository Flutter dan Django, serta mengidentifikasi pekerjaan Profil yang
   perlu diselesaikan agar modul lain dapat menggunakan autentikasi bersama.
2. **Backend Django REST Framework.** Membantu penyusunan endpoint autentikasi
   dan profil, validasi, serta pembatasan field dan akses agar data pribadi tidak
   ditampilkan kepada pengguna yang tidak berhak.
3. **Implementasi Flutter.** Membantu pembuatan dan revisi halaman registrasi,
   profil sendiri, edit profil, serta daftar dan filter donor.
4. **Integrasi antarmodul.** Membantu menyiapkan sesi login bersama agar request
   dari modul lain dapat menggunakan autentikasi yang sama.
5. **Desain dan debugging.** Membantu menyesuaikan tampilan berdasarkan acuan
   desain dan umpan balik saya, serta menelusuri masalah pada form dan pesan
   validasi.
6. **Pengujian.** Membantu menyusun dan menjalankan pemeriksaan Flutter dan
   Django, serta mencoba alur integrasi terhadap backend lokal.

## Contoh penerapan

Contoh berikut merangkum arahan yang diberikan, bukan kutipan prompt persis.

| Tujuan | Arahan | Hasil bantuan dan peninjauan |
| --- | --- | --- |
| Perencanaan | Periksa progres dan rencanakan penyelesaian modul Profil. | AI memeriksa kode Flutter dan Django, lalu mengidentifikasi kebutuhan profil sendiri, autentikasi, dan ketergantungan modul lain. |
| Privasi | Pastikan API profil tidak mengembalikan data pribadi yang tidak diperlukan. | Field pada serializer dibatasi dan pemeriksaan akses diuji; respons tidak hanya mengandalkan penyembunyian data di tampilan Flutter. |
| Integrasi | Siapkan sesi login yang dapat digunakan modul anggota lain. | AI membantu meneruskan sesi ke request modul terkait. Integrasi tetap perlu dikoordinasikan dengan penanggung jawab masing-masing modul. |
| Tampilan | Sesuaikan halaman Profil dan form dengan desain serta koreksi yang saya berikan. | Widget direvisi secara bertahap, termasuk tampilan dan pesan kesalahan pada form. |
| Verifikasi | Jalankan pemeriksaan setelah perubahan dan laporkan batasnya. | AI menjalankan analyzer, tes, dan mencoba alur integrasi lokal; hasil tes tidak dianggap sebagai bukti bahwa seluruh alur di PWS sudah teruji. |

## Peninjauan dan keterbatasan

- Saran dan kode AI ditinjau kembali dan disesuaikan dengan struktur repository
  serta kebutuhan kelompok.
- Pada tahap awal, endpoint profil masih bersifat read-only dan serializer
  berisiko mengembalikan field yang tidak diperlukan. Implementasi dan pengujian
  kemudian diarahkan untuk membatasi field serta mendukung kebutuhan profil
  pengguna sendiri.
- Autentikasi merupakan ketergantungan bersama, sehingga perubahan pada sesi
  perlu diperiksa bersama integrasi modul anggota lain.
- Kesesuaian tampilan dengan desain dan keberhasilan transaksi pada perangkat
  serta PWS tidak dapat disimpulkan hanya dari unit/widget test.

## Pengecekan

Pada pemeriksaan tahap pengembangan tanggal 5 Desember 2026:

- `flutter analyze` bersih dan `flutter test` menghasilkan **37 tes lulus**
  pada kondisi kode saat itu.
- Tes Django untuk modul Profil menghasilkan **57 tes lulus**.
- Integrasi Flutter–Django lokal dengan database terisolasi dicoba untuk alur
  donor: registrasi, edit profil, logout, dan login kembali.

Angka di atas adalah hasil pemeriksaan pada tahap tersebut, **bukan** jumlah
tes terkini atau bukti seluruh fitur sudah diuji di APK final dan PWS.
