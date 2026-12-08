// FORM BUAT DAN EDIT DONASI
// initial null berarti buat, initial terisi berarti edit. TextEditingController
// menyimpan teks; _start/_end menyimpan UTC; _form memanggil semua validator.
// Alur Simpan: validasi -> DonationFormInput -> onSubmit dari halaman pemanggil
// -> service POST/PATCH -> pop(true) jika berhasil; gagal tetap di form.
// Form tidak membuat login sendiri dan tidak menentukan donor dari input.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';

import '../venue/venue_service.dart';
import 'donation.dart';
import 'donation_form_input.dart';
import 'donation_service.dart';

export 'donation_form_input.dart';

/// Form untuk membuat atau mengubah donasi melalui callback penyimpanan.
class DonationFormScreen extends StatefulWidget {
  const DonationFormScreen({
    super.key,
    this.initial,
    required this.onSubmit,
    this.venueService,
    this.pickPhoto,
  });
  final Donation? initial;
  final Future<void> Function(DonationFormInput input) onSubmit;
  final VenueService? venueService;
  final Future<XFile?> Function()? pickPhoto;

  @override
  State<DonationFormScreen> createState() => _DonationFormScreenState();
}

class _DonationFormScreenState extends State<DonationFormScreen> {
  // GlobalKey memberi akses ke validate() milik Form. Nilai isian, status saving,
  // foto, dan error server disimpan dalam State karena dapat berubah saat interaksi.
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _portions;
  late final TextEditingController _note;
  late Future<List<String>> _venues;
  String? _location;
  DateTime? _start;
  DateTime? _end;
  bool _saving = false;
  String? _serverMessage;
  final Map<String, String> _serverErrors = {};
  List<String> _venueNames = [];
  Uint8List? _photo;
  String? _photoName;

  // Periksa ukuran dan signature file; backend memvalidasi ulang unggahan.
  Future<void> _choosePhoto() async {
    try {
      // Pemilih foto dapat diganti saat tes. null berarti pengguna membatalkan;
      // mounted memastikan hasil async tidak diterapkan pada layar yang sudah tutup.
      final file =
          await (widget.pickPhoto?.call() ??
              ImagePicker().pickImage(source: ImageSource.gallery));
      if (file == null || !mounted) return;
      final size = await file.length();
      if (size == 0 || size > 5 * 1024 * 1024) {
        throw const FormatException('Pilih foto maksimal 5 MB.');
      }
      final bytes = await file.readAsBytes();
      // Signature adalah byte awal isi file, bukan ekstensi namanya. Ini pemeriksaan
      // awal di klien; Django/Pillow tetap memvalidasi gambar di server.
      const png = [137, 80, 78, 71, 13, 10, 26, 10];
      final isPng =
          bytes.length >= 8 &&
          List.generate(8, (i) => bytes[i] == png[i]).every((same) => same);
      final isJpeg =
          bytes.length >= 3 &&
          bytes[0] == 255 &&
          bytes[1] == 216 &&
          bytes[2] == 255;
      if (!isPng && !isJpeg) {
        throw const FormatException('Gunakan foto JPG atau PNG.');
      }
      if (!mounted) return;
      setState(() {
        _photo = bytes;
        _photoName = isPng ? 'foto.png' : 'foto.jpg';
      });
    } catch (error) {
      if (!mounted) return;
      final message = error is FormatException
          ? error.message
          : 'Foto belum dapat dipilih. Coba lagi.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  // Gunakan daftar Venue nyata dari modul teman; nama venue yang sudah dibaca
  // juga dipakai validasi agar pengguna tidak mengirim lokasi sembarang.
  Future<List<String>> _loadVenues() async {
    final venues = await (widget.venueService ?? VenueService()).fetchVenues();
    _venueNames =
        venues
            .map((v) => v.nama)
            .where((name) => name.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    return _venueNames;
  }

  @override
  // Isi controller dan waktu dari initial saat edit; buat mulai kosong. Future
  // Venue disimpan sekali agar build tidak mengulang request yang sama.
  void initState() {
    super.initState();
    // initial terisi untuk edit; jika null form dimulai dalam keadaan kosong.
    final item = widget.initial;
    _name = TextEditingController(text: item?.name ?? '');
    _portions = TextEditingController(
      text: item?.portionCount.toString() ?? '',
    );
    _note = TextEditingController(text: item?.note ?? '');
    _location = item?.location;
    _start = item?.availableAt.toUtc();
    _end = item?.pickupEndsAt.toUtc();
    _venues = _loadVenues();
  }

  @override
  // TextEditingController yang dibuat form harus dilepas ketika halaman ditutup.
  void dispose() {
    _name.dispose();
    _portions.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickTime(bool start) async {
    // Date picker menampilkan jam WIB tanpa bergantung zona perangkat.
    final current =
        (start ? _start : _end)?.add(const Duration(hours: 7)) ??
        DateTime.now().toUtc().add(const Duration(hours: 7));
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime(current.year, current.month, current.day),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
    );
    if (time == null || !mounted) return;
    // Jam pilihan pengguna dibaca sebagai WIB. DateTime.utc dengan jam dikurangi 7
    // mengubahnya menjadi instant UTC, termasuk jika melewati tanggal sebelumnya.
    final utc = DateTime.utc(
      date.year,
      date.month,
      date.day,
      time.hour - 7,
      time.minute,
    );
    setState(() {
      if (start) {
        _start = utc;
      } else {
        _end = utc;
      }
    });
  }

  // Validasi lokal dulu, lalu kirim input lewat callback create atau update.
  Future<void> _save() async {
    // Buang pesan validasi server sebelumnya lalu cek semua field. Jika tidak
    // valid, hentikan sebelum memanggil HTTP; isian pengguna tetap dipertahankan.
    _serverErrors.clear();
    if (!_form.currentState!.validate()) return;
    if (_location == null || !_venueNames.contains(_location)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih venue yang tersedia.')),
      );
      return;
    }
    setState(() {
      _saving = true;
      _serverMessage = null;
    });
    try {
      // Callback ini disediakan pembuka halaman: buat memakai service.create dan
      // edit memakai service.update. Form yang sama tidak perlu menduplikasi HTTP.
      await widget.onSubmit(
        DonationFormInput(
          name: _name.text.trim(),
          portions: int.parse(_portions.text),
          location: _location!,
          start: _start!,
          end: _end!,
          note: _note.text.trim(),
          photo: _photo,
          photoName: _photoName,
        ),
      );
      // Tutup halaman hanya setelah request berhasil. Nilai true mengabari layar
      // sebelumnya untuk memuat ulang daftar/detail.
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        String message = 'Donasi belum dapat disimpan. Coba lagi.';
        // Error validasi DRF dipetakan kembali ke field atau pesan umum.
        if (error is DonationWriteException) {
          if (error.statusCode == 400) {
            // Error DRF biasanya map nama_field -> list pesan. Ambil pesan pertama setiap
            // field agar validator dapat menampilkannya di bawah input terkait.
            for (final entry in error.errors.entries) {
              final values = entry.value is List
                  ? entry.value as List
                  : [entry.value];
              if (values.isNotEmpty && values.first != null) {
                _serverErrors[entry.key] = values.first.toString();
              }
            }
            message =
                _serverErrors['detail'] ??
                _serverErrors['non_field_errors'] ??
                'Periksa kembali isian donasi.';
          } else if (error.statusCode == 401 || error.statusCode == 403) {
            message = 'Akses ditolak. Periksa sesi dan hak akses donor.';
          }
        }
        setState(() => _serverMessage = message);
        if (_serverErrors.isNotEmpty) _form.currentState?.validate();
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
      // finally selalu dijalankan setelah sukses/gagal untuk mengaktifkan kembali
      // tombol Simpan. Pemeriksaan mounted tetap diperlukan setelah await.
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Mode menentukan judul dan aturan stok. Edit stok 0 berarti menandai habis,
    // bukan menghapus data donasi atau klaimnya.
    final edit = widget.initial != null;
    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(context).textTheme
            .apply(fontFamily: 'DonationPoppins'),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xffe4d8b6), width: 2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xff19532b), width: 2),
          ),
        ),
      ),
      child: Scaffold(
        backgroundColor: const Color(0xfffbf6e8),
        appBar: AppBar(
          backgroundColor: const Color(0xfffbf6e8),
          title: Text(edit ? 'Edit donasi' : 'Buat donasi'),
        ),
        body: SafeArea(
          child: Form(
            key: _form,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                // Konten bisa digulir ketika layar sempit atau keyboard terbuka. Scaffold
                // menyesuaikan ruang keyboard; lebar form dibatasi agar nyaman di tablet.
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const Text(
                      'DONASI',
                      style: TextStyle(
                        color: Color(0xfff86015),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      edit ? 'EDIT DONASI' : 'BUAT DONASI',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: Color(0xff19532b),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Isi data makanan surplus supaya penerima bisa melihatnya.',
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: const Color(0xffe4d8b6)),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Area unggah foto memanggil picker; selama menyimpan aksi memilih foto
                          // dinonaktifkan agar input tidak berubah di tengah request.
                          InkWell(
                            onTap: _saving ? null : _choosePhoto,
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 22,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xfff3e8cc),
                                border: Border.all(
                                  color: const Color(0xff19532b),
                                ),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Column(
                                children: [
                                  SvgPicture.asset('assets/donasi/image.svg'),
                                  const SizedBox(height: 8),
                                  Text(
                                    _photo == null
                                        ? 'Tambah foto makanan'
                                        : 'Ganti foto makanan',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xff19532b),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'JPG/PNG, maks. 5 MB',
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (_serverErrors['foto'] != null)
                            Text(
                              _serverErrors['foto']!,
                              style: const TextStyle(color: Color(0xffb00020)),
                            ),
                          // Pratinjau berasal dari byte pilihan lokal. Hapus foto pilihan hanya
                          // membatalkan unggahan baru; tidak menghapus foto lama di server.
                          if (_photo != null) ...[
                            const SizedBox(height: 8),
                            Image.memory(
                              _photo!,
                              height: 120,
                              fit: BoxFit.contain,
                            ),
                            TextButton(
                              onPressed: () => setState(() {
                                _photo = null;
                                _photoName = null;
                              }),
                              child: const Text('Hapus foto pilihan'),
                            ),
                          ],
                          const SizedBox(height: 12),
                          // Kelompok nama: cek wajib dan panjang maksimal, lalu tampilkan error
                          // field nama dari server jika validasi lokal sudah lolos.
                          const _FormLabel('Nama makanan'),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _name,
                            maxLength: 140,
                            decoration: const InputDecoration(
                              hintText: 'Nama makanan',
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? 'Nama makanan wajib diisi.'
                                : _serverErrors['nama'],
                          ),
                          const SizedBox(height: 12),
                          // Kelompok stok: nilai harus bulat dan dalam batas database. Membuat donasi
                          // memerlukan stok positif; mengedit boleh 0 untuk status habis.
                          const _FormLabel('Jumlah porsi'),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _portions,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              // Izinkan tanda minus agar validator bisa menjelaskan
                              // kesalahannya, bukan diam-diam mengubah -1 menjadi 1.
                              TextInputFormatter.withFunction((
                                oldValue,
                                newValue,
                              ) {
                                return RegExp(r'^-?\d*$')
                                        .hasMatch(newValue.text)
                                    ? newValue
                                    : oldValue;
                              }),
                            ],
                            decoration: const InputDecoration(
                              hintText: 'Masukkan jumlah porsi',
                            ),
                            validator: (value) {
                              // Bedakan kosong, bukan angka, kurang dari minimum,
                              // dan melebihi maksimum agar pesan sesuai masalahnya.
                              if (value == null || value.isEmpty) {
                                return 'Jumlah porsi wajib diisi.';
                              }
                              final amount = int.tryParse(value);
                              if (amount == null) {
                                return 'Masukkan jumlah porsi berupa angka bulat.';
                              }
                              if (amount < (edit ? 0 : 1)) {
                                return edit
                                    ? 'Jumlah porsi minimal 0.'
                                    : 'Jumlah porsi minimal 1.';
                              }
                              if (amount > 2147483647) {
                                return 'Jumlah porsi melebihi maksimal 2.147.483.647.';
                              }
                              return _serverErrors['jumlah_porsi'];
                            },
                          ),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                // Waktu menggunakan FormField agar ikut validate(). didChange mengabari field
                                // setelah picker selesai; waktu berakhir harus sesudah mulai dan masih di depan.
                                child: FormField<DateTime>(
                                  validator: (_) => _start == null
                                      ? 'Pilih waktu mulai.'
                                      : _serverErrors['waktu_tersedia'],
                                  builder: (field) => _TimeField(
                                    label: 'Tersedia mulai',
                                    value: _start,
                                    error: field.errorText,
                                    onTap: () async {
                                      await _pickTime(true);
                                      if (mounted) field.didChange(_start);
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: FormField<DateTime>(
                                  validator: (_) {
                                    if (_end == null) {
                                      return 'Pilih batas pengambilan.';
                                    }
                                    if (_start != null &&
                                        !_end!.isAfter(_start!)) {
                                      return 'Batas harus setelah waktu mulai.';
                                    }
                                    if (!_end!.isAfter(
                                      DateTime.now().toUtc(),
                                    )) {
                                      return 'Batas harus di masa depan.';
                                    }
                                    return _serverErrors['waktu_akhir_pengambilan'];
                                  },
                                  builder: (field) => _TimeField(
                                    label: 'Berakhir',
                                    value: _end,
                                    error: field.errorText,
                                    onTap: () async {
                                      await _pickTime(false);
                                      if (mounted) field.didChange(_end);
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const _FormLabel('Lokasi ambil (venue)'),
                          const SizedBox(height: 6),
                          // Kelompok lokasi menunggu Venue. Kegagalan menyediakan retry; data sukses
                          // menjadi opsi dropdown dan dasar pemeriksaan lokasi yang boleh disimpan.
                          FutureBuilder<List<String>>(
                            future: _venues,
                            builder: (context, snapshot) {
                              if (snapshot.hasError) {
                                return TextButton(
                                  onPressed: () => setState(() {
                                    _venues = _loadVenues();
                                  }),
                                  child: const Text(
                                    'Lokasi gagal dimuat. Coba lagi',
                                  ),
                                );
                              }
                              final names = snapshot.data ?? [];
                              return DropdownButtonFormField<String>(
                                initialValue: names.contains(_location)
                                    ? _location
                                    : _serverErrors['lokasi'],
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  hintText: 'Pilih venue',
                                ),
                                items: [
                                  for (final name in names)
                                    DropdownMenuItem(
                                      value: name,
                                      child: Text(
                                        name,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                                onChanged: snapshot.hasData
                                    ? (value) =>
                                          setState(() => _location = value)
                                    : null,
                                validator: (_) =>
                                    _location == null ||
                                        !names.contains(_location)
                                    ? 'Pilih venue yang tersedia.'
                                    : null,
                              );
                            },
                          ),
                          const SizedBox(height: 12),
                          // Catatan opsional dibatasi 200 karakter sesuai backend; error server tetap
                          // bisa ditampilkan jika input ditolak saat transaksi.
                          const _FormLabel('Deskripsi'),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _note,
                            maxLength: 200,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              hintText: 'Catatan untuk penerima (opsional)',
                            ),
                            validator: (_) => _serverErrors['catatan'],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Pesan umum ditampilkan di form agar tidak hilang setelah SnackBar selesai.
                    // Tombol Batal/Simpan dinonaktifkan saat saving untuk mencegah pengiriman ganda.
                    if (_serverMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          _serverMessage!,
                          style: const TextStyle(color: Color(0xffb00020)),
                        ),
                      ),
                    Row(
                      children: [
                        OutlinedButton(
                          onPressed: _saving
                              ? null
                              : () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xff19532b),
                            side: const BorderSide(
                              color: Color(0xff19532b),
                              width: 2,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text('Batal'),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: _saving ? null : _save,
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xfff86015),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              _saving ? 'Menyimpan…' : 'Simpan donasi',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Komponen label/pemilih waktu; hanya menampilkan WIB dan memanggil callback picker.
class _TimeField extends StatelessWidget {
  const _TimeField({
    required this.label,
    required this.value,
    required this.error,
    required this.onTap,
  });
  final String label;
  final DateTime? value;
  final String? error;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final wib = value?.toUtc().add(const Duration(hours: 7));
    String two(int number) => number.toString().padLeft(2, '0');
    final text = wib == null
        ? 'Pilih waktu'
        : '${two(wib.day)}/${two(wib.month)} ${two(wib.hour)}:${two(wib.minute)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FormLabel(label),
        const SizedBox(height: 6),
        InkWell(
          onTap: onTap,
          child: InputDecorator(
            decoration: InputDecoration(
              errorText: error,
              suffixIcon: const Icon(Icons.calendar_today_outlined),
            ),
            child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ),
      ],
    );
  }
}

// Label konsisten untuk seluruh isian agar gaya teks tidak ditulis berbeda-beda.
class _FormLabel extends StatelessWidget {
  const _FormLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      color: Color(0xff19532b),
      fontWeight: FontWeight.bold,
      fontSize: 13,
    ),
  );
}
