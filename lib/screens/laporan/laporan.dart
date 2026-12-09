import 'dart:convert';

import '../../auth/auth_session.dart';

class Laporan {
  Laporan.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      judul = json['judul'] as String,
      mulai = DateTime.parse(json['periode_mulai'] as String),
      selesai = DateTime.parse(json['periode_selesai'] as String),
      statusLabel = json['status_label'] as String,
      catatan = json['catatan'] as String? ?? '',
      totalPorsi = json['total_porsi'] as int?,
      jumlahDonor = json['jumlah_donor'] as int?,
      jumlahPenerima = json['jumlah_penerima'] as int?,
      jumlahKlaim = json['jumlah_klaim'] as int?,
      dibuatOleh = json['dibuat_oleh'] as String?,
      rincianDonor = (json['rincian_donor'] as List?)
          ?.map((item) => RincianDonor.fromJson(item as Map<String, dynamic>))
          .toList();

  final int id;
  final String judul;
  final DateTime mulai;
  final DateTime selesai;
  final String statusLabel;
  final String catatan;
  final int? totalPorsi, jumlahDonor, jumlahPenerima, jumlahKlaim;
  final String? dibuatOleh;
  final List<RincianDonor>? rincianDonor;

  String get periode => '${tanggalLaporan(mulai)} – ${tanggalLaporan(selesai)}';
}

class RincianDonor {
  RincianDonor.fromJson(Map<String, dynamic> json)
    : nama = json['nama'] as String,
      jenis = json['jenis'] as String,
      totalPorsi = json['total_porsi'] as int,
      jumlahPenerima = json['jumlah_penerima'] as int;

  final String nama, jenis;
  final int totalPorsi, jumlahPenerima;
}

class HalamanLaporan {
  HalamanLaporan.fromJson(Map<String, dynamic> json)
    : laporan = (json['results'] as List)
          .map((item) => Laporan.fromJson(item as Map<String, dynamic>))
          .toList(),
      jumlah = json['count'] as int,
      berikutnya = json['next'] != null,
      sebelumnya = json['previous'] != null;

  final List<Laporan> laporan;
  final int jumlah;
  final bool berikutnya, sebelumnya;
}

class LaporanService {
  LaporanService(this.session);
  final AuthSession session;
  static const path = '/laporan/api/laporan/';

  Future<HalamanLaporan> daftar(int page) async {
    final response = await session
        .send('GET', '$path?page=$page')
        .timeout(const Duration(seconds: 20));
    return HalamanLaporan.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  Future<Laporan> detail(int id) async {
    final response = await session
        .send('GET', '$path$id/')
        .timeout(const Duration(seconds: 20));
    return Laporan.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }
}

String pesanLaporan(Object? error) {
  if (error is AuthException) {
    switch (error.status) {
      case 401:
      case 403:
        return 'Masuk dengan akun admin untuk melihat laporan.';
      case 404:
        return 'Laporan atau halaman ini sudah tidak tersedia.';
      default:
        return 'Server belum dapat memuat laporan. Silakan coba lagi.';
    }
  }
  return 'Laporan belum dapat dimuat. Periksa koneksi dan coba lagi.';
}

String angkaLaporan(int? value) {
  if (value == null) return 'Belum dihitung';
  return value.toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (match) => '${match[1]}.',
  );
}

String tanggalLaporan(DateTime value) {
  const bulan = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${value.day} ${bulan[value.month - 1]} ${value.year}';
}
