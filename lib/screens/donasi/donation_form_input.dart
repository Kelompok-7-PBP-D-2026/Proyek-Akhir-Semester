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
  final String name;
  final int portions;
  final String location;
  final DateTime start;
  final DateTime end;
  final String note;
  final Uint8List? photo;
  final String? photoName;

  Map<String, dynamic> toJson() => {
    'nama': name,
    'jumlah_porsi': portions,
    'lokasi': location,
    'waktu_tersedia': start.toUtc().toIso8601String(),
    'waktu_akhir_pengambilan': end.toUtc().toIso8601String(),
    'catatan': note,
  };
}
