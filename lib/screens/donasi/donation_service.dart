import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../config/api_config.dart';
import 'donation.dart';
import 'donation_form_input.dart';

class DonationPage {
  const DonationPage({required this.items, required this.totalCount});

  final List<Donation> items;
  final int totalCount;
}

/// Mengisolasi komunikasi HTTP modul Donasi dari kode tampilan.
class DonationService {
  DonationService({http.Client? client, Uri? endpoint, this.headersProvider})
    : _client = client ?? http.Client(),
      _endpoint = endpoint ?? ApiConfig.donasi;

  final http.Client _client;
  final Uri _endpoint;

  /// Disediakan oleh integrasi autentikasi bersama; jangan menyimpan kredensial di sini.
  final Future<Map<String, String>> Function()? headersProvider;

  Uri _detailUri(int id) {
    final base = _endpoint;
    return base.replace(path: '${base.path}$id/');
  }

  Future<Donation> create(DonationFormInput input) =>
      _write('POST', _endpoint, input, 201);
  Future<Donation> update(int id, DonationFormInput input) =>
      _write('PATCH', _detailUri(id), input, 200);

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

  Future<Donation> _write(
    String method,
    Uri uri,
    DonationFormInput input,
    int expected,
  ) async {
    final headers = <String, String>{
      'Accept': 'application/json',
      ...?await headersProvider?.call(),
    };
    final fields = input.toJson();
    late final http.Response response;
    if (input.photo != null) {
      final request = http.MultipartRequest(method, uri)
        ..headers.addAll(headers);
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
      headers['Content-Type'] = 'application/json';
      final request = http.Request(method, uri)
        ..headers.addAll(headers)
        ..body = jsonEncode(fields);
      response = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 15)),
      ).timeout(const Duration(seconds: 15));
    }
    if (response.statusCode != expected) throw _writeError(response);
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Format respons Donasi tidak dikenali.');
    }
    return Donation.fromJson(decoded);
  }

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

  Future<DonationPage> fetchDonations({
    String query = '',
    String location = '',
    String time = '',
    String status = '',
    bool mine = false,
  }) async {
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

    final items = decoded.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Format item Donasi tidak dikenali.');
      }
      return Donation.fromJson(item);
    }).toList();
    return DonationPage(items: items, totalCount: items.length);
  }
}

class DonationWriteException implements Exception {
  const DonationWriteException(this.statusCode, this.errors);
  final int statusCode;
  final Map<String, dynamic> errors;
}

class DonationRequestException implements Exception {
  const DonationRequestException(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'Gagal memuat donasi (HTTP $statusCode).';
}
