import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mbg_mobile/screens/donasi/donation_service.dart';
import 'package:mbg_mobile/screens/donasi/donation_form_input.dart';

void main() {
  DonationFormInput input({bool photo = false}) => DonationFormInput(
    name: 'Nasi',
    portions: 2,
    location: 'Fasilkom UI',
    start: DateTime.utc(2027, 1, 1, 2),
    end: DateTime.utc(2027, 1, 1, 4),
    note: 'Halal',
    photo: photo ? Uint8List.fromList([1, 2, 3]) : null,
    photoName: photo ? 'foto.png' : null,
  );
  const detailJson =
      '{"id":7,"nama":"Nasi","jumlah_porsi":2,"lokasi":"Fasilkom UI","waktu_tersedia":"2027-01-01T02:00:00Z","waktu_akhir_pengambilan":"2027-01-01T04:00:00Z","status":"tersedia","status_tampilan":"Tersedia"}';
  group('DonationService', () {
    test(
      'list and detail include supplied session and parse ownership',
      () async {
        final service = DonationService(
          headersProvider: () async => {'X-Test-Session': 'owner'},
          client: MockClient((request) async {
            expect(request.headers['X-Test-Session'], 'owner');
            final item = (jsonDecode(detailJson) as Map<String, dynamic>)
              ..['can_edit'] = true;
            return http.Response(
              jsonEncode(request.url.path.endsWith('/7/') ? item : [item]),
              200,
            );
          }),
        );
        expect((await service.fetchDonations()).items.single.canEdit, true);
        final detail = await service.fetchDetail(7);
        expect(detail.canEdit, true);
        expect(detail.toJson().containsKey('can_edit'), false);
      },
    );

    test('rejects invalid dates and malformed list items', () async {
      final item = (jsonDecode(detailJson) as Map<String, dynamic>)
        ..['waktu_akhir_pengambilan'] = 'bukan tanggal';
      final badDate = DonationService(
        client: MockClient((_) async => http.Response(jsonEncode([item]), 200)),
      );
      await expectLater(badDate.fetchDonations(), throwsFormatException);
      final badItem = DonationService(
        client: MockClient((_) async => http.Response('[42]', 200)),
      );
      await expectLater(badItem.fetchDonations(), throwsFormatException);
    });
    test('creates JSON with session headers and without donor field', () async {
      final service = DonationService(
        headersProvider: () async => {'X-CSRFToken': 'test-token'},
        client: MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.headers['X-CSRFToken'], 'test-token');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['nama'], 'Nasi');
          expect(body['waktu_tersedia'], '2027-01-01T02:00:00.000Z');
          expect(body.containsKey('donor'), false);
          return http.Response(detailJson, 201);
        }),
      );
      expect((await service.create(input())).id, 7);
    });

    test(
      'updates with multipart photo and preserves server validation errors',
      () async {
        final service = DonationService(
          client: MockClient((request) async {
            expect(request.method, 'PATCH');
            expect(request.url.path, endsWith('/donasi/api/donasi/7/'));
            expect(
              request.headers['content-type'],
              startsWith('multipart/form-data;'),
            );
            expect(request.body, contains('name="foto"'));
            expect(request.body, contains('filename="foto.png"'));
            return http.Response(
              '{"jumlah_porsi":["Porsi tidak valid."]}',
              400,
            );
          }),
        );
        await expectLater(
          service.update(7, input(photo: true)),
          throwsA(
            isA<DonationWriteException>().having(
              (e) => e.errors['jumlah_porsi'],
              'field errors',
              ['Porsi tidak valid.'],
            ),
          ),
        );
      },
    );

    test(
      'deletes detail and requests mine using supplied session headers',
      () async {
        final requests = <String>[];
        final service = DonationService(
          headersProvider: () async => {'X-CSRFToken': 'token'},
          client: MockClient((request) async {
            requests.add(request.method);
            expect(request.headers['X-CSRFToken'], 'token');
            if (request.method == 'DELETE') {
              expect(request.url.path, endsWith('/donasi/api/donasi/7/'));
              return http.Response('', 204);
            }
            expect(request.url.queryParameters['mine'], '1');
            return http.Response('[]', 200);
          }),
        );
        await service.delete(7);
        await service.fetchDonations(mine: true);
        expect(requests, ['DELETE', 'GET']);
      },
    );
    test('sends selected filters to the DRF endpoint', () async {
      final client = MockClient((request) async {
        expect(request.url.queryParameters, {
          'q': 'nasi',
          'lokasi': 'Fasilkom UI',
          'waktu': 'besok',
          'status': 'tersedia',
        });
        return http.Response('[]', 200);
      });
      await DonationService(client: client).fetchDonations(
        query: 'nasi',
        location: 'Fasilkom UI',
        time: 'besok',
        status: 'tersedia',
      );
    });
    test('parses a DRF list response', () async {
      final client = MockClient((request) async {
        expect(request.headers['Accept'], 'application/json');
        return http.Response(
          jsonEncode([
            {
              'id': 7,
              'nama': 'Nasi kotak seminar',
              'jumlah_porsi': 12,
              'lokasi': 'Fasilkom UI',
              'waktu_tersedia': '2026-11-20T08:00:00+07:00',
              'waktu_akhir_pengambilan': '2026-11-20T11:00:00+07:00',
              'status': 'tersedia',
              'status_tampilan': 'Tersedia',
              'catatan': 'Halal',
              'foto_url': null,
            },
          ]),
          200,
          headers: const {'content-type': 'application/json'},
        );
      });

      final page = await DonationService(client: client).fetchDonations();

      expect(page.totalCount, 1);
      expect(page.items, hasLength(1));
      expect(page.items.single.name, 'Nasi kotak seminar');
      expect(page.items.single.portionCount, 12);
      expect(page.items.single.statusLabel, 'Tersedia');
    });

    test(
      'throws a meaningful exception for an unsuccessful response',
      () async {
        final client = MockClient((_) async => http.Response('', 503));

        expect(
          DonationService(client: client).fetchDonations(),
          throwsA(
            isA<DonationRequestException>().having(
              (error) => error.statusCode,
              'statusCode',
              503,
            ),
          ),
        );
      },
    );
  });
}
