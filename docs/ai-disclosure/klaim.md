
Pengembangan modul ini memanfaatkan **Claude (Anthropic)** sebagai alat bantu untuk perencanaan, penulisan struktur kode, penulisan test, dan debugging. AI dipakai secara interaktif: saya memberi brief fitur, potongan kode, pesan error, dan gambar desain Figma.

### Bentuk penggunaan

1. **Perencanaan dan struktur.** Menguraikan kebutuhan dari kode backend Django (`api.py`, `serializers.py`, `services.py`, dan lainnya) menjadi struktur file Flutter, pembagian layar, dan alur antar halaman, termasuk memilih tampilan berdasarkan peran akun.
2. **Penulisan kode.** Layar Klaim Saya, Detail Klaim, form klaim, dan Klaim Masuk, tambahan method pada `ClaimService`, serta komponen bersama di `klaim_ui.dart`.
3. **Penyesuaian interface.** Menggunakan screenshot Figma dan gambar MBG Design System sebagai acuan warna, tipografi, radius, dan tata letak.
4. **Integrasi antarmodul.** Membaca kode modul Autentikasi, Venue, dan Donasi yang saya kirim, lalu menyarankan titik sambung: `sharedSession.moduleClient`, `VenuePinMap`, `currentUserLocation()`, `haversineKm`, font bundel Donasi, dan tombol Klaim di detail donasi.
5. **Debugging.** Menganalisis pesan error.
6. **Pengujian.** Menyusun test model, service, dan screen.

### Peninjauan implementasi

Kode dan saran dari Claude saya perlakukan sebagai bahan awal yang kemudian saya tinjau kembali
- Claude tidak dapat menjalankan Flutter di lingkungannya, jadi seluruh kode dan test **saya jalankan sendiri** dengan `flutter analyze` dan `flutter test`
- Hasil disesuaikan dengan struktur proyek yang sudah ada, termasuk sesi login dari modul Autentikasi, peta dan jarak dari modul Venue, serta font bundel modul Donasi.
- Kesesuaian dengan desain dan perilaku di server saya periksa langsung pada aplikasi. 
