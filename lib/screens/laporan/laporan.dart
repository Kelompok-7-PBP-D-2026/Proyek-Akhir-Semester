import 'dart:convert';

import '../../auth/auth_session.dart';

class Laporan {
  Laporan.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      judul = json['judul'] as String,
      mulai = DateTime.parse(json['periode_mulai'] as String),
      selesai = DateTime.parse(json['periode_selesai'] as String),
      status = json['status'] as String? ?? '',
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
  final String status;
  final String statusLabel;
  final String catatan;
  final int? totalPorsi, jumlahDonor, jumlahPenerima, jumlahKlaim;
  final String? dibuatOleh;
  final List<RincianDonor>? rincianDonor;

  String get periode => '${tanggalLaporan(mulai)} \u2013 ${tanggalLaporan(selesai)}';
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

class PratinjauLaporan {
  PratinjauLaporan.fromJson(Map<String, dynamic> json)
    : totalPorsi = json['total_porsi'] as int,
      jumlahDonor = json['jumlah_donor'] as int,
      jumlahPenerima = json['jumlah_penerima'] as int,
      jumlahKlaim = json['jumlah_klaim'] as int;

  final int totalPorsi, jumlahDonor, jumlahPenerima, jumlahKlaim;
}

class LaporanService {
  LaporanService(this.session);
  final AuthSession session;
  static const path = '/laporan/api/laporan/';
  static const _timeout = Duration(seconds: 20);

  Future<HalamanLaporan> daftar(
    int page, {
    String query = '',
    String status = '',
  }) async {
    final params = <String, String>{
      'page': '$page',
      if (query.trim().isNotEmpty) 'q': query.trim(),
      if (status.isNotEmpty) 'status': status,
    };
    final uri = Uri(path: path, queryParameters: params);
    final response = await session.send('GET', uri.toString()).timeout(_timeout);
    return HalamanLaporan.fromJson(_decodeMap(response.bodyBytes));
  }

  Future<Laporan> detail(int id) async {
    final response = await session.send('GET', '$path$id/').timeout(_timeout);
    return Laporan.fromJson(_decodeMap(response.bodyBytes));
  }

  Future<PratinjauLaporan> pratinjau({
    required DateTime periodeMulai,
    required DateTime periodeSelesai,
  }) async {
    final uri = Uri(
      path: '${path}pratinjau/',
      queryParameters: {
        'periode_mulai': isoTanggalLaporan(periodeMulai),
        'periode_selesai': isoTanggalLaporan(periodeSelesai),
      },
    );
    final response = await session.send('GET', uri.toString()).timeout(_timeout);
    return PratinjauLaporan.fromJson(_decodeMap(response.bodyBytes));
  }

  Future<PratinjauLaporan> ringkasan() async {
    final response = await session
        .send('GET', '${path}ringkasan/')
        .timeout(_timeout);
    return PratinjauLaporan.fromJson(_decodeMap(response.bodyBytes));
  }

  Future<Laporan> buat({
    String judul = '',
    required DateTime periodeMulai,
    required DateTime periodeSelesai,
    String catatan = '',
  }) async {
    final response = await session
        .send(
          'POST',
          path,
          body: _payload(
            judul: judul,
            periodeMulai: periodeMulai,
            periodeSelesai: periodeSelesai,
            catatan: catatan,
          ),
        )
        .timeout(_timeout);
    return Laporan.fromJson(_decodeMap(response.bodyBytes));
  }

  Future<Laporan> ubah(
    int id, {
    String judul = '',
    required DateTime periodeMulai,
    required DateTime periodeSelesai,
    String catatan = '',
  }) async {
    final response = await session
        .send(
          'PATCH',
          '$path$id/',
          body: _payload(
            judul: judul,
            periodeMulai: periodeMulai,
            periodeSelesai: periodeSelesai,
            catatan: catatan,
          ),
        )
        .timeout(_timeout);
    return Laporan.fromJson(_decodeMap(response.bodyBytes));
  }

  Future<void> hapus(int id) async {
    await session.send('DELETE', '$path$id/').timeout(_timeout);
  }

  Future<Laporan> hitungUlang(int id) async {
    final response = await session
        .send('POST', '$path$id/hitung-ulang/')
        .timeout(_timeout);
    return Laporan.fromJson(_decodeMap(response.bodyBytes));
  }

  Uri exportUrl(int id, String format) =>
      session.baseUrl.resolve('/laporan/$id/ekspor.$format');

  Map<String, dynamic> _payload({
    required String judul,
    required DateTime periodeMulai,
    required DateTime periodeSelesai,
    required String catatan,
  }) => {
    'judul': judul.trim(),
    'periode_mulai': isoTanggalLaporan(periodeMulai),
    'periode_selesai': isoTanggalLaporan(periodeSelesai),
    'catatan': catatan.trim(),
  };

  Map<String, dynamic> _decodeMap(List<int> bodyBytes) =>
      jsonDecode(utf8.decode(bodyBytes)) as Map<String, dynamic>;
}

String? _ekstrakPesanServer(String body) {
  try {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) return null;
    final detail = decoded['detail'];
    if (detail is String && detail.trim().isNotEmpty) return detail.trim();
    final errors = decoded['errors'];
    if (errors is Map<String, dynamic>) {
      final messages = <String>[];
      for (final entry in errors.entries) {
        final list = entry.value;
        if (list is List) {
          for (final item in list) {
            if (item is Map && item['message'] is String) {
              messages.add((item['message'] as String).trim());
            }
          }
        }
      }
      if (messages.isNotEmpty) return messages.join(' ');
    }
  } catch (_) {}
  return null;
}

String pesanLaporan(Object? error) {
  if (error is AuthException) {
    switch (error.status) {
      case 400:
        return _ekstrakPesanServer(error.body) ??
            'Data laporan tidak valid. Periksa kembali isian Anda.';
      case 401:
      case 403:
        return 'Masuk dengan akun admin untuk melihat laporan.';
      case 404:
        return 'Laporan atau halaman ini sudah tidak tersedia.';
      case 503:
        return _ekstrakPesanServer(error.body) ??
            'Data klaim belum dapat dihitung. Silakan coba lagi.';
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

String isoTanggalLaporan(DateTime value) {
  final y = value.year.toString().padLeft(4, '0');
  final m = value.month.toString().padLeft(2, '0');
  final d = value.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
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
