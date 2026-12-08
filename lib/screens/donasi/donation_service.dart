// KOMUNIKASI HTTP DONASI
// Satu pintu GET/POST/PATCH/DELETE ke DRF. Widget tidak perlu tahu cara menyusun
// header, multipart, atau parsing respons. Client dapat berasal dari sesi bersama.
// HTTP gagal dilempar sebagai exception agar halaman/controller memilih pesan UI.

import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../config/api_config.dart';
import 'donation.dart';
import 'donation_form_input.dart';

// Wadah hasil daftar: items adalah kumpulan Donation; totalCount adalah
// jumlah hasil pada respons list yang diterima (API saat ini tidak dipaginasi).
class DonationPage {
  const DonationPage({required this.items, required this.totalCount});

  final List<Donation> items;
  final int totalCount;
}

/// Mengisolasi komunikasi HTTP modul Donasi dari kode tampilan.
class DonationService {
  // Dependensi dapat disuntikkan saat tes. Saat aplikasi berjalan, caller biasanya
  // memberikan session.moduleClient agar request memakai sesi akun yang sama.
  DonationService({http.Client? client, Uri? endpoint, this.headersProvider})
    : _client = client ?? http.Client(),
      _endpoint = endpoint ?? ApiConfig.donasi;

  final http.Client _client;
  final Uri _endpoint;

  /// Disediakan oleh integrasi autentikasi bersama; jangan menyimpan kredensial di sini.
  final Future<Map<String, String>> Function()? headersProvider;

  // Tambahkan ID pada endpoint koleksi: /donasi/api/donasi/ -> /.../7/.
  Uri _detailUri(int id) {
    final base = _endpoint;
    return base.replace(path: '${base.path}$id/');
  }

  // POST membuat objek baru dan mengharapkan HTTP 201. Donor tidak dikirim dari
  // form: backend menetapkannya dari user yang sedang login.
  Future<Donation> create(DonationFormInput input) =>
      _write('POST', _endpoint, input, 201);
  // PATCH mengubah objek yang ID-nya dipilih dan mengharapkan HTTP 200.
  Future<Donation> update(int id, DonationFormInput input) =>
      _write('PATCH', _detailUri(id), input, 200);

  // DELETE mengharapkan HTTP 204; server tetap memeriksa kepemilikan donor.
  Future<void> delete(int id) async {
    final response = await _client
        .delete(
          _detailUri(id),
          headers: {
            'Accept': 'application/json',
            ...?await headersProvider?.call(),
          },
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 204) throw _writeError(response);
  }

  // Bagian bersama create/update: siapkan header dan payload, kirim request,
  // periksa status, lalu ubah JSON hasil penyimpanan menjadi Donation.
  Future<Donation> _write(
    String method,
    Uri uri,
    DonationFormInput input,
    int expected,
  ) async {
    // Header tambahan dapat memuat CSRF dari penyedia sesi. Accept meminta JSON;
    // Content-Type multipart dibuat oleh MultipartRequest saat ada file.
    final headers = <String, String>{
      'Accept': 'application/json',
      ...?await headersProvider?.call(),
    };
    final fields = input.toJson();
    late final http.Response response;
    // Foto dikirim sebagai multipart; tanpa foto cukup JSON.
    if (input.photo != null) {
      final request = http.MultipartRequest(method, uri)
        ..headers.addAll(headers);
      // Field multipart harus berupa string, sedangkan foto dimasukkan ke bagian file.
      request.fields.addAll(
        fields.map((key, value) => MapEntry(key, value.toString())),
      );
      request.files.add(
        http.MultipartFile.fromBytes(
          'foto',
          input.photo!,
          filename: input.photoName ?? 'foto.jpg',
        ),
      );
      response = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 15)),
      ).timeout(const Duration(seconds: 15));
    } else {
      // Tanpa foto, encode map input sebagai JSON; tidak perlu membungkus file kosong.
      headers['Content-Type'] = 'application/json';
      final request = http.Request(method, uri)
        ..headers.addAll(headers)
        ..body = jsonEncode(fields);
      response = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 15)),
      ).timeout(const Duration(seconds: 15));
    }
    // Status yang tidak sesuai dianggap gagal. UTF-8 menjaga nama/catatan beraksen
    // tetap benar, dan pengecekan Map menolak respons yang bukan detail JSON.
    if (response.statusCode != expected) throw _writeError(response);
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Format respons Donasi tidak dikenali.');
    }
    return Donation.fromJson(decoded);
  }

  // Ambil detail error validasi DRF (misalnya nama/jumlah_porsi). Jika server
  // mengembalikan HTML, status HTTP tetap disimpan tanpa memaksa parsing JSON.
  DonationWriteException _writeError(http.Response response) {
    Map<String, dynamic> errors = {};
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) errors = decoded;
    } on FormatException {
      /* Respons non-JSON tetap dilaporkan dengan kode HTTP. */
    }
    return DonationWriteException(response.statusCode, errors);
  }

  // GET satu donasi. Status sukses harus 200 dan body harus objek JSON,
  // kemudian model memeriksa field/tanggal yang dipakai layar detail.
  Future<Donation> fetchDetail(int id) async {
    final uri = _detailUri(id);
    final response = await _client
        .get(
          uri,
          headers: {
            'Accept': 'application/json',
            ...?await headersProvider?.call(),
          },
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw DonationRequestException(response.statusCode);
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Format detail Donasi tidak dikenali.');
    }
    return Donation.fromJson(decoded);
  }

  // GET daftar dengan query parameter dari controller. Hasil yang diharapkan
  // adalah array DRF; tidak mengganti respons gagal dengan data contoh.
  Future<DonationPage> fetchDonations({
    String query = '',
    String location = '',
    String time = '',
    String status = '',
    bool mine = false,
  }) async {
    // Filter kosong tidak dikirim sehingga server memakai daftar default.
    final parameters = <String, String>{
      if (query.isNotEmpty) 'q': query,
      if (location.isNotEmpty) 'lokasi': location,
      if (time.isNotEmpty) 'waktu': time,
      if (status.isNotEmpty) 'status': status,
      if (mine) 'mine': '1',
    };
    final response = await _client
        .get(
          _endpoint.replace(
            queryParameters: parameters.isEmpty ? null : parameters,
          ),
          headers: {
            'Accept': 'application/json',
            ...?await headersProvider?.call(),
          },
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw DonationRequestException(response.statusCode);
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) {
      throw const FormatException('Format respons Donasi tidak dikenali.');
    }

    // Ubah setiap objek JSON menjadi model yang aman dipakai widget.
    final items = decoded.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Format item Donasi tidak dikenali.');
      }
      return Donation.fromJson(item);
    }).toList();
    return DonationPage(items: items, totalCount: items.length);
  }
}

// Error transaksi membawa status HTTP dan pesan per field untuk ditampilkan form.
class DonationWriteException implements Exception {
  const DonationWriteException(this.statusCode, this.errors);
  final int statusCode;
  final Map<String, dynamic> errors;
}

// Error baca menyimpan status HTTP agar UI membedakan masalah sesi dan server.
class DonationRequestException implements Exception {
  const DonationRequestException(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'Gagal memuat donasi (HTTP $statusCode).';
}
