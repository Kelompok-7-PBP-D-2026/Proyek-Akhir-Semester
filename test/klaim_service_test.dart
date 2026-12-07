import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mbg_mobile/screens/klaim/claim_service.dart';

import 'klaim_test_support.dart';

ClaimService serviceFor(
  Future<http.Response> Function(http.Request) handler, {
  AuthHeadersProvider? authHeaders,
}) {
  return ClaimService(client: MockClient(handler), authHeaders: authHeaders);
}

TypeMatcher<ClaimApiException> apiError(int status) =>
    isA<ClaimApiException>().having((e) => e.statusCode, 'statusCode', status);

void main() {
  group('request yang dikirim', () {
    test('fetchClaims mengirim page, page_size, dan status', () async {
      late http.Request seen;
      final service = serviceFor((request) async {
        seen = request;
        return jsonResponse({
          'count': 12,
          'next': 'https://contoh.test/?page=2',
          'results': [claimJson(id: 1)],
        });
      });

      final page = await service.fetchClaims(status: 'pending');

      expect(seen.method, 'GET');
      expect(seen.url.path, '/klaim/api/claim/');
      expect(seen.url.queryParameters['status'], 'pending');
      expect(seen.url.queryParameters['page'], '1');
      // Layar memuat semua klaim sekaligus untuk menghitung chip filter.
      expect(seen.url.queryParameters['page_size'], '50');
      expect(page.count, 12);
      expect(page.hasNext, isTrue);
      expect(page.items.single.foodName, 'Nasi ayam bakar box');
    });

    test('fetchClaims tidak mengirim status bila kosong', () async {
      late http.Request seen;
      final service = serviceFor((request) async {
        seen = request;
        return jsonResponse({'count': 0, 'next': null, 'results': []});
      });

      final page = await service.fetchClaims();

      expect(seen.url.queryParameters.containsKey('status'), isFalse);
      expect(page.items, isEmpty);
      expect(page.hasNext, isFalse);
    });

    test('fetchClaim mengambil detail beserta timeline dan lokasi', () async {
      late http.Request seen;
      final service = serviceFor((request) async {
        seen = request;
        return jsonResponse(
          claimJson(id: 5, venue: {'lat': -6.36, 'lng': 106.82}),
        );
      });

      final claim = await service.fetchClaim(5);

      expect(seen.url.path, '/klaim/api/claim/5/');
      expect(claim.id, 5);
      expect(claim.timeline, isNotEmpty);
      expect(claim.location, isNotNull);
    });

    test('fetchFormInfo mengambil data form untuk satu donasi', () async {
      late http.Request seen;
      final service = serviceFor((request) async {
        seen = request;
        return jsonResponse(formInfoJson());
      });

      final info = await service.fetchFormInfo(3);

      expect(seen.url.path, '/klaim/api/claim/form/3/');
      expect(info.canClaim, isTrue);
    });

    test('createClaim mengirim JSON yang benar', () async {
      late http.Request seen;
      final service = serviceFor((request) async {
        seen = request;
        return jsonResponse(claimJson(id: 9), 201);
      });

      final claim = await service.createClaim(
        donationId: 4,
        portions: 2,
        pickupTime: '2026-12-07T15:00:00+07:00',
        note: 'Bawa wadah sendiri',
      );

      expect(seen.method, 'POST');
      expect(seen.url.path, '/klaim/api/claim/');
      expect(seen.headers['Content-Type'], contains('application/json'));
      expect(jsonDecode(seen.body), {
        'donation_id': 4,
        'portions': 2,
        'pickup_time': '2026-12-07T15:00:00+07:00',
        'note': 'Bawa wadah sendiri',
      });
      expect(claim.id, 9);
    });

    test('createClaim tidak mengirim note yang kosong', () async {
      late http.Request seen;
      final service = serviceFor((request) async {
        seen = request;
        return jsonResponse(claimJson(), 201);
      });

      await service.createClaim(
        donationId: 4,
        portions: 1,
        pickupTime: '2026-12-07T15:00:00+07:00',
      );

      expect((jsonDecode(seen.body) as Map).containsKey('note'), isFalse);
    });

    test('cancelClaim memakai POST ke endpoint batal', () async {
      late http.Request seen;
      final service = serviceFor((request) async {
        seen = request;
        return jsonResponse(claimJson(id: 7, status: 'cancelled'));
      });

      final claim = await service.cancelClaim(7);

      expect(seen.method, 'POST');
      expect(seen.url.path, '/klaim/api/claim/7/cancel/');
      expect(claim.status, 'cancelled');
    });

    test('fetchIncoming mengirim page_size dan status', () async {
      late http.Request seen;
      final service = serviceFor((request) async {
        seen = request;
        return jsonResponse({
          'count': 1,
          'next': null,
          'results': [incomingJson()],
        });
      });

      final page = await service.fetchIncoming(status: 'expired', pageSize: 50);

      expect(seen.url.path, '/klaim/api/incoming/');
      expect(seen.url.queryParameters['status'], 'expired');
      expect(seen.url.queryParameters['page_size'], '50');
      expect(page.items.single.recipientName, 'Rina Sari');
    });

    test('fetchStats membaca tiga angka', () async {
      final service = serviceFor((request) async {
        expect(request.url.path, '/klaim/api/incoming/stats/');
        return jsonResponse({'waiting': 2, 'picked_up': 1, 'not_picked': 3});
      });

      final stats = await service.fetchStats();

      expect(stats.waiting, 2);
      expect(stats.pickedUp, 1);
      expect(stats.notPicked, 3);
    });

    test('verifyCode mengirim kode dan mengembalikan pesan server', () async {
      late http.Request seen;
      final service = serviceFor((request) async {
        seen = request;
        return jsonResponse({
          'detail': 'Kode cocok. 2 porsi sudah diserahkan.',
        });
      });

      final message = await service.verifyCode(3, 'MBG-7K2Q');

      expect(seen.method, 'POST');
      expect(seen.url.path, '/klaim/api/incoming/3/verify/');
      expect(jsonDecode(seen.body), {'pickup_code': 'MBG-7K2Q'});
      expect(message, 'Kode cocok. 2 porsi sudah diserahkan.');
    });

    test('deleteIncoming memakai DELETE', () async {
      late http.Request seen;
      final service = serviceFor((request) async {
        seen = request;
        return jsonResponse({'detail': 'Klaim berhasil dihapus.'});
      });

      final message = await service.deleteIncoming(8);

      expect(seen.method, 'DELETE');
      expect(seen.url.path, '/klaim/api/incoming/8/');
      expect(message, 'Klaim berhasil dihapus.');
    });

    test('fetchRole mengembalikan peran, atau null bila tidak ada', () async {
      var role = 'donor';
      final service = serviceFor((request) async {
        expect(request.url.path, '/klaim/api/claim/role/');
        return jsonResponse({'role': role});
      });

      expect(await service.fetchRole(), 'donor');
      role = 'penerima';
      expect(await service.fetchRole(), 'penerima');

      final empty = serviceFor((_) async => jsonResponse({'role': null}));
      expect(await empty.fetchRole(), isNull);
    });

    test('header autentikasi ikut terkirim di setiap request', () async {
      late http.Request seen;
      final service = serviceFor((request) async {
        seen = request;
        return jsonResponse({'count': 0, 'next': null, 'results': []});
      }, authHeaders: () async => {'Cookie': 'sessionid=abc123'});

      await service.fetchClaims();

      expect(seen.headers['Cookie'], 'sessionid=abc123');
      expect(seen.headers['Accept'], 'application/json');
    });
  });

  group('penanganan error', () {
    test('403 ditandai sebagai masalah autentikasi', () async {
      final service = serviceFor(
        (_) async => jsonResponse({
          'detail': 'Authentication credentials were not provided.',
        }, 403),
      );

      await expectLater(
        service.fetchClaims(),
        throwsA(
          apiError(403)
              .having((e) => e.isAuthProblem, 'isAuthProblem', isTrue)
              .having(
                (e) => e.message,
                'message',
                'Authentication credentials were not provided.',
              ),
        ),
      );
    });

    test('401 tanpa detail memakai pesan masuk dulu', () async {
      final service = serviceFor((_) async => http.Response('', 401));

      await expectLater(
        service.fetchClaims(),
        throwsA(
          apiError(401).having(
            (e) => e.message,
            'message',
            'Masuk dulu untuk melihat klaim.',
          ),
        ),
      );
    });

    test('404 tanpa detail memakai pesan data tidak ditemukan', () async {
      final service = serviceFor((_) async => http.Response('', 404));

      await expectLater(
        service.fetchClaim(1),
        throwsA(
          apiError(404)
              .having((e) => e.message, 'message', 'Data tidak ditemukan.'),
        ),
      );
    });

    test('400 memakai pesan detail dari server', () async {
      final service = serviceFor(
        (_) async =>
            jsonResponse({'detail': 'Porsi yang tersisa hanya 1.'}, 400),
      );

      await expectLater(
        service.createClaim(donationId: 1, portions: 3, pickupTime: 'x'),
        throwsA(
          apiError(400)
              .having((e) => e.isAuthProblem, 'isAuthProblem', isFalse)
              .having(
                (e) => e.message,
                'message',
                'Porsi yang tersisa hanya 1.',
              ),
        ),
      );
    });

    test('kesalahan per field DRF digabung menjadi satu pesan', () async {
      final service = serviceFor(
        (_) async => jsonResponse({
          'portions': ['Jumlah porsi minimal 1.'],
          'note': ['Catatan terlalu panjang.'],
        }, 400),
      );

      await expectLater(
        service.createClaim(donationId: 1, portions: 0, pickupTime: 'x'),
        throwsA(
          apiError(400).having(
            (e) => e.message,
            'message',
            'Jumlah porsi minimal 1. Catatan terlalu panjang.',
          ),
        ),
      );
    });

    test('500 tanpa detail memakai pesan umum', () async {
      final service = serviceFor(
        (_) async => http.Response('<html>error</html>', 500),
      );

      await expectLater(
        service.fetchClaims(),
        throwsA(
          apiError(
            500,
          ).having((e) => e.message, 'message', 'Permintaan gagal (HTTP 500).'),
        ),
      );
    });

    test(
      'respons sukses yang bukan objek JSON melempar FormatException',
      () async {
        final service = serviceFor((_) async => jsonResponse([1, 2, 3]));

        await expectLater(service.fetchClaim(1), throwsFormatException);
      },
    );
  });
}
