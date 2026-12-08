// DATA KIRIM FORM DONASI
// Menampung input yang sudah lolos validasi untuk create/update. Berbeda dengan
// Donation (data yang dibaca), file ini hanya berisi nilai yang boleh dikirim donor.
// DonationService memilih JSON biasa atau multipart jika ada foto.

import 'dart:typed_data';

/// Input transaksi Donasi. Tanggal dikirim sebagai ISO 8601 dengan zona waktu.
class DonationFormInput {
  const DonationFormInput({
    required this.name,
    required this.portions,
    required this.location,
    required this.start,
    required this.end,
    required this.note,
    this.photo,
    this.photoName,
  });
  // Nilai teks, stok, lokasi, dan waktu berasal dari form. photo adalah byte gambar;
  // photoName membantu server mengenali nama file saat multipart.
  final String name;
  final int portions;
  final String location;
  final DateTime start;
  final DateTime end;
  final String note;
  final Uint8List? photo;
  final String? photoName;

  // Tanggal dipastikan UTC lalu ditulis sebagai ISO 8601 agar zona perangkat tidak
  // menggeser waktu. Foto tidak masuk JSON; service mengunggahnya sebagai file.
  Map<String, dynamic> toJson() => {
    'nama': name,
    'jumlah_porsi': portions,
    'lokasi': location,
    'waktu_tersedia': start.toUtc().toIso8601String(),
    'waktu_akhir_pengambilan': end.toUtc().toIso8601String(),
    'catatan': note,
  };
}
