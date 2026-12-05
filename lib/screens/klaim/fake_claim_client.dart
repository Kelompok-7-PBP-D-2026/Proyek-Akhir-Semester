import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Client palsu untuk uji UI tanpa server dan login. Hapus setelah login siap.
http.Client fakeClaimClient() {
  final claims = <Map<String, dynamic>>[];
  final now = DateTime.now();
  final deadline = now.add(const Duration(hours: 3));

  // Slot tiap 30 menit sampai batas ambil.
  List<Map<String, String>> slots() {
    var t = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute < 30 ? 30 : 0,
    ).add(Duration(hours: now.minute < 30 ? 0 : 1));
    final out = <Map<String, String>>[];
    while (t.isBefore(deadline)) {
      final hh = t.hour.toString().padLeft(2, '0');
      final mm = t.minute.toString().padLeft(2, '0');
      out.add({
        'value': t.toIso8601String(),
        'label': '${t.day}/${t.month}/${t.year}, $hh.$mm',
      });
      t = t.add(const Duration(minutes: 30));
    }
    return out;
  }

  http.Response json(Object body, [int status = 200]) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  return MockClient((request) async {
    final path = request.url.path;

    if (request.method == 'GET' && path.contains('/klaim/api/claim/form/')) {
      return json({
        'can_claim': true,
        'blocker': null,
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
        'slots': slots(),
        'location': {'lat': -6.3645, 'lng': 106.8287},
      });
    }

    if (request.method == 'POST' && path.endsWith('/klaim/api/claim/')) {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final claim = {
        'id': claims.length + 1,
        'donation_id': body['donation_id'],
        'food_name': 'Nasi ayam bakar box',
        'donor_name': 'BEM Fasilkom UI',
        'pickup_location': 'Lobi Gedung A',
        'portions': body['portions'],
        'pickup_time': body['pickup_time'],
        'expires_at': deadline.toIso8601String(),
        'note': body['note'] ?? '',
        'pickup_code': 'MBG-7K2Q',
        'status': 'pending',
        'display_status_label': 'Menunggu',
        'can_cancel': true,
        'created_at': DateTime.now().toIso8601String(),
      };
      claims.insert(0, claim);
      return json(claim, 201);
    }

    if (request.method == 'GET' && path.endsWith('/klaim/api/claim/')) {
      return json({'count': claims.length, 'next': null, 'results': claims});
    }

    return json({'detail': 'Data tidak ditemukan.'}, 404);
  });
}
