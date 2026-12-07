// Bahan bersama untuk test modul Klaim: data contoh dan server palsu.
//
// Server palsu memakai MockClient, jadi test berjalan lewat ClaimService yang
// asli (termasuk parsing JSON) tanpa jaringan, login, atau perangkat.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mbg_mobile/screens/klaim/claim_service.dart';

const klaimLabels = {
  'pending': 'Menunggu',
  'picked_up': 'Sudah diambil',
  'cancelled': 'Dibatalkan',
  'expired': 'Kedaluwarsa',
};

http.Response jsonResponse(Object? body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

List<Map<String, String>> timelineFor(String status) {
  final steps = <Map<String, String>>[
    {'label': 'Klaim dikirim', 'caption': '16 Okt, 10.12', 'state': 'done'},
  ];
  switch (status) {
    case 'picked_up':
      steps.add({
        'label': 'Makanan diambil',
        'caption': '16 Okt, 14.00',
        'state': 'done',
      });
    case 'cancelled':
      steps.add({
        'label': 'Klaim dibatalkan pengguna',
        'caption': '16 Okt, 11.00',
        'state': 'failed',
      });
    case 'expired':
      steps.add({
        'label': 'Klaim kedaluwarsa',
        'caption': '16 Okt, 14.30',
        'state': 'failed',
      });
    default:
      steps.add({
        'label': 'Makanan diambil',
        'caption': 'Menunggu kamu datang',
        'state': 'pending',
      });
  }
  return steps;
}

/// Ubah status sebuah klaim dan perbarui kolom turunannya, seperti server.
void applyStatus(Map<String, dynamic> claim, String status) {
  claim['status'] = status;
  claim['display_status_label'] = klaimLabels[status];
  claim['can_cancel'] = status == 'pending';
  claim['can_verify'] = status == 'pending';
  claim['timeline'] = timelineFor(status);
}

/// Klaim milik penerima (bentuk daftar dan detail sekaligus).
Map<String, dynamic> claimJson({
  int id = 1,
  String food = 'Nasi ayam bakar box',
  String donor = 'BEM Fasilkom UI',
  String location = 'Lobi Gedung A',
  int portions = 2,
  String status = 'pending',
  String code = 'MBG-7K2Q',
  String note = '',
  Map<String, dynamic>? venue,
}) {
  final pickup = DateTime.now().toUtc().add(const Duration(hours: 1));
  final claim = <String, dynamic>{
    'id': id,
    'donation_id': id,
    'food_name': food,
    'donor_name': donor,
    'pickup_location': location,
    'portions': portions,
    'pickup_time': pickup.toIso8601String(),
    'expires_at': pickup.add(const Duration(minutes: 30)).toIso8601String(),
    'note': note,
    'pickup_code': code,
    'created_at': DateTime.now().toUtc().toIso8601String(),
    'picked_up_at': null,
    'location': venue,
  };
  applyStatus(claim, status);
  return claim;
}

/// Klaim masuk, sebagaimana dilihat donor (tanpa kode ambil).
Map<String, dynamic> incomingJson({
  int id = 1,
  String recipient = 'Rina Sari',
  String food = 'Nasi ayam bakar box',
  int portions = 2,
  String status = 'pending',
  String note = '',
}) {
  final pickup = DateTime.now().toUtc().add(const Duration(hours: 1));
  final claim = <String, dynamic>{
    'id': id,
    'food_name': food,
    'portions': portions,
    'pickup_time': pickup.toIso8601String(),
    'expires_at': pickup.add(const Duration(minutes: 30)).toIso8601String(),
    'note': note,
    'recipient_name': recipient,
    'recipient_label': '$recipient (2506 xxxx)',
    'created_at': DateTime.now().toUtc().toIso8601String(),
    'picked_up_at': null,
  };
  applyStatus(claim, status);
  return claim;
}

/// Jawaban GET /klaim/api/claim/form/{id}/.
Map<String, dynamic> formInfoJson({bool canClaim = true, String? blocker}) {
  final deadline = DateTime.now().toUtc().add(const Duration(hours: 3));
  final first = DateTime.now().toUtc().add(const Duration(hours: 1));
  return {
    'can_claim': canClaim,
    'blocker': blocker,
    'donation': {
      'id': 1,
      'food_name': 'Nasi ayam bakar box',
      'donor_name': 'BEM Fasilkom UI',
      'pickup_location': 'Lobi Gedung A',
      'available_portions': 26,
      'pickup_deadline': deadline.toIso8601String(),
    },
    'max_portions': 3,
    'note_max_length': 140,
    'grace_minutes': 30,
    'slots': canClaim
        ? [
            {'value': first.toIso8601String(), 'label': '7 Des 2026, 15.00'},
            {
              'value': first.add(const Duration(minutes: 30)).toIso8601String(),
              'label': '7 Des 2026, 15.30',
            },
          ]
        : <Map<String, String>>[],
    'location': null,
  };
}

/// Server Klaim palsu: menyimpan data di memori dan mencatat semua request.
class FakeKlaimServer {
  FakeKlaimServer({
    List<Map<String, dynamic>>? claims,
    List<Map<String, dynamic>>? incoming,
    this.role = 'penerima',
    this.pickupCode = 'MBG-7K2Q',
  }) : claims = claims ?? <Map<String, dynamic>>[],
       incoming = incoming ?? <Map<String, dynamic>>[];

  final List<Map<String, dynamic>> claims;
  final List<Map<String, dynamic>> incoming;
  String? role;
  final String pickupCode;
  Map<String, dynamic> formInfo = formInfoJson();

  /// Bila diisi, semua request dijawab dengan status ini.
  int? failStatus;
  String failDetail = 'Authentication credentials were not provided.';
  String? createError;
  String? cancelError;

  final List<http.Request> requests = [];
  int _nextId = 100;

  late final ClaimService service = ClaimService(client: MockClient(_handle));

  /// Request yang cocok dengan metode dan pola path.
  List<http.Request> requestsTo(String method, String pathPattern) => requests
      .where(
        (r) => r.method == method && RegExp(pathPattern).hasMatch(r.url.path),
      )
      .toList();

  Map<String, dynamic>? _find(List<Map<String, dynamic>> rows, String rawId) {
    final id = int.parse(rawId);
    for (final row in rows) {
      if (row['id'] == id) return row;
    }
    return null;
  }

  Map<String, dynamic> _page(
    List<Map<String, dynamic>> rows,
    http.Request request,
  ) {
    final status = request.url.queryParameters['status'] ?? '';
    final visible = rows
        .where((c) => status.isEmpty || c['status'] == status)
        .toList();
    return {'count': visible.length, 'next': null, 'results': visible};
  }

  Future<http.Response> _handle(http.Request request) async {
    requests.add(request);
    final failure = failStatus;
    if (failure != null) return jsonResponse({'detail': failDetail}, failure);

    final path = request.url.path;
    final method = request.method;
    const notFound = {'detail': 'Data tidak ditemukan.'};

    if (method == 'GET' && path.endsWith('/klaim/api/claim/role/')) {
      return jsonResponse({'role': role});
    }
    if (method == 'GET' && path.contains('/klaim/api/claim/form/')) {
      return jsonResponse(formInfo);
    }

    final cancel = RegExp(r'/klaim/api/claim/(\d+)/cancel/$').firstMatch(path);
    if (method == 'POST' && cancel != null) {
      final claim = _find(claims, cancel.group(1)!);
      if (claim == null) return jsonResponse(notFound, 404);
      final error = cancelError;
      if (error != null) return jsonResponse({'detail': error}, 400);
      if (claim['status'] != 'pending') {
        return jsonResponse({'detail': 'Klaim ini sudah tidak aktif.'}, 400);
      }
      applyStatus(claim, 'cancelled');
      return jsonResponse(claim);
    }

    final detail = RegExp(r'/klaim/api/claim/(\d+)/$').firstMatch(path);
    if (method == 'GET' && detail != null) {
      final claim = _find(claims, detail.group(1)!);
      return claim == null ? jsonResponse(notFound, 404) : jsonResponse(claim);
    }
    if (method == 'GET' && path.endsWith('/klaim/api/claim/')) {
      return jsonResponse(_page(claims, request));
    }
    if (method == 'POST' && path.endsWith('/klaim/api/claim/')) {
      final error = createError;
      if (error != null) return jsonResponse({'detail': error}, 400);
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final claim = claimJson(
        id: _nextId++,
        portions: body['portions'] as int,
        note: (body['note'] ?? '') as String,
      );
      claims.insert(0, claim);
      return jsonResponse(claim, 201);
    }

    if (method == 'GET' && path.endsWith('/klaim/api/incoming/stats/')) {
      int count(List<String> statuses) =>
          incoming.where((c) => statuses.contains(c['status'])).length;
      return jsonResponse({
        'waiting': count(['pending']),
        'picked_up': count(['picked_up']),
        'not_picked': count(['cancelled', 'expired']),
      });
    }
    final verify = RegExp(r'/klaim/api/incoming/(\d+)/verify/$')
        .firstMatch(path);
    if (method == 'POST' && verify != null) {
      final claim = _find(incoming, verify.group(1)!);
      if (claim == null) return jsonResponse(notFound, 404);
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final code = (body['pickup_code'] as String).trim().toUpperCase();
      if (code != pickupCode) {
        return jsonResponse({
          'detail': 'Kode tidak cocok. Periksa lagi dengan penerima.',
        }, 400);
      }
      applyStatus(claim, 'picked_up');
      return jsonResponse({
        'detail':
            'Kode cocok. ${claim['portions']} porsi ${claim['food_name']} sudah diserahkan.',
        'claim': claim,
      });
    }
    final delete = RegExp(r'/klaim/api/incoming/(\d+)/$').firstMatch(path);
    if (method == 'DELETE' && delete != null) {
      final claim = _find(incoming, delete.group(1)!);
      if (claim == null) return jsonResponse(notFound, 404);
      if (claim['status'] != 'expired' && claim['status'] != 'cancelled') {
        return jsonResponse({
          'detail': 'Hanya klaim yang tidak diambil yang bisa dihapus.',
        }, 400);
      }
      incoming.remove(claim);
      return jsonResponse({'detail': 'Klaim berhasil dihapus.'});
    }
    if (method == 'GET' && path.endsWith('/klaim/api/incoming/')) {
      return jsonResponse(_page(incoming, request));
    }

    return jsonResponse(notFound, 404);
  }
}

/// Pasang [home] di MaterialApp dengan layar setinggi 3000 supaya semua
/// item daftar terbangun dan bisa ditemukan.
Future<void> pumpApp(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(900, 3000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pumpAndSettle();
}
