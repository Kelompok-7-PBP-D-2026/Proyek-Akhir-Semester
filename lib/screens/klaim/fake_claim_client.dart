import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Client palsu untuk uji UI tanpa server dan login. Hapus setelah login siap.
/// Mendukung: daftar (+filter status), detail, form, buat, dan batalkan klaim.
http.Client fakeClaimClient() {
  const months = [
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
  const labels = {
    'pending': 'Menunggu',
    'picked_up': 'Sudah diambil',
    'cancelled': 'Dibatalkan',
    'expired': 'Kedaluwarsa',
  };
  const venue = {'lat': -6.3645, 'lng': 106.8287};

  final now = DateTime.now();
  final deadline = now.add(const Duration(hours: 3));
  var nextId = 6;

  String two(int n) => n.toString().padLeft(2, '0');
  String short(DateTime d) =>
      '${d.day} ${months[d.month - 1]}, ${two(d.hour)}.${two(d.minute)}';

  Map<String, dynamic> seed(
    int id,
    String food,
    String donor,
    String location,
    int portions,
    String status,
    DateTime pickup,
  ) {
    return {
      'id': id,
      'donation_id': id,
      'food_name': food,
      'donor_name': donor,
      'pickup_location': location,
      'portions': portions,
      'pickup_time': pickup.toIso8601String(),
      'expires_at': pickup.add(const Duration(minutes: 30)).toIso8601String(),
      'note': '',
      'pickup_code': 'MBG-7K${id}Q',
      'status': status,
      'created_at': pickup.subtract(const Duration(hours: 2)).toIso8601String(),
      'picked_up_at': status == 'picked_up' ? pickup.toIso8601String() : null,
    };
  }

  final claims = <Map<String, dynamic>>[
    seed(
      1,
      'Nasi ayam bakar box',
      'BEM Fasilkom UI',
      'Lobi Gedung A',
      2,
      'pending',
      now.add(const Duration(hours: 1)),
    ),
    seed(
      2,
      'Roti isi dan snack',
      'UKM Pecinta Alam',
      'Gedung Pusat Kegiatan',
      1,
      'pending',
      now.add(const Duration(hours: 2)),
    ),
    seed(
      3,
      'Salad dan buah potong',
      'FEB UI',
      'Kantin FEB',
      2,
      'picked_up',
      now.subtract(const Duration(days: 1)),
    ),
    seed(
      4,
      'Kue basah seminar',
      'FMIPA',
      'Aula FMIPA',
      3,
      'picked_up',
      now.subtract(const Duration(days: 2)),
    ),
    seed(
      5,
      'Nasi goreng kantin',
      'Kantin Teknik',
      'Kantin Teknik',
      1,
      'cancelled',
      now.subtract(const Duration(days: 3)),
    ),
  ];

  Map<String, dynamic> summary(Map<String, dynamic> c) => {
    ...c,
    'display_status_label': labels[c['status']],
    'can_cancel': c['status'] == 'pending',
  };

  Map<String, dynamic> detail(Map<String, dynamic> c) {
    final created = DateTime.parse(c['created_at'] as String);
    final steps = <Map<String, String>>[
      {'label': 'Klaim dikirim', 'caption': short(created), 'state': 'done'},
    ];
    switch (c['status']) {
      case 'picked_up':
        steps.add({
          'label': 'Makanan diambil',
          'caption': short(DateTime.parse(c['pickup_time'] as String)),
          'state': 'done',
        });
      case 'cancelled':
        steps.add({
          'label': 'Klaim dibatalkan pengguna',
          'caption': short(DateTime.now()),
          'state': 'failed',
        });
      case 'expired':
        steps.add({
          'label': 'Klaim kedaluwarsa',
          'caption': short(DateTime.parse(c['expires_at'] as String)),
          'state': 'failed',
        });
      default:
        steps.add({
          'label': 'Makanan diambil',
          'caption': 'Menunggu kamu datang',
          'state': 'pending',
        });
    }
    return {...summary(c), 'timeline': steps, 'location': venue};
  }

  List<Map<String, String>> slots() {
    var t = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute < 30 ? 30 : 0,
    );
    if (now.minute >= 30) t = t.add(const Duration(hours: 1));
    final out = <Map<String, String>>[];
    while (t.isBefore(deadline)) {
      out.add({
        'value': t.toIso8601String(),
        'label':
            '${t.day} ${months[t.month - 1]} ${t.year}, ${two(t.hour)}.${two(t.minute)}',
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

  Map<String, dynamic>? byId(String raw) {
    final id = int.parse(raw);
    for (final c in claims) {
      if (c['id'] == id) return c;
    }
    return null;
  }

  final cancelRe = RegExp(r'/klaim/api/claim/(\d+)/cancel/$');
  final detailRe = RegExp(r'/klaim/api/claim/(\d+)/$');

  return MockClient((request) async {
    final path = request.url.path;
    final isGet = request.method == 'GET';
    final isPost = request.method == 'POST';

    if (isGet && path.contains('/klaim/api/claim/form/')) {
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
        'location': venue,
      });
    }

    final cancelMatch = cancelRe.firstMatch(path);
    if (isPost && cancelMatch != null) {
      final claim = byId(cancelMatch.group(1)!);
      if (claim == null) return json({'detail': 'Data tidak ditemukan.'}, 404);
      if (claim['status'] != 'pending') {
        return json({'detail': 'Klaim ini sudah tidak aktif.'}, 400);
      }
      claim['status'] = 'cancelled';
      return json(detail(claim));
    }

    final detailMatch = detailRe.firstMatch(path);
    if (isGet && detailMatch != null) {
      final claim = byId(detailMatch.group(1)!);
      if (claim == null) return json({'detail': 'Data tidak ditemukan.'}, 404);
      return json(detail(claim));
    }

    if (isGet && path.endsWith('/klaim/api/claim/')) {
      final status = request.url.queryParameters['status'] ?? '';
      final rows = claims
          .where((c) => status.isEmpty || c['status'] == status)
          .map(summary)
          .toList();
      return json({'count': rows.length, 'next': null, 'results': rows});
    }

    if (isPost && path.endsWith('/klaim/api/claim/')) {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final id = nextId++;
      final claim =
          seed(
              id,
              'Nasi ayam bakar box',
              'BEM Fasilkom UI',
              'Lobi Gedung A',
              body['portions'] as int,
              'pending',
              DateTime.parse(body['pickup_time'] as String),
            )
            ..['note'] = body['note'] ?? ''
            ..['created_at'] = DateTime.now().toIso8601String();
      claims.insert(0, claim);
      return json(detail(claim), 201);
    }

    return json({'detail': 'Data tidak ditemukan.'}, 404);
  });
}
