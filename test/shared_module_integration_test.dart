import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mbg_mobile/auth/auth_session.dart';
import 'package:mbg_mobile/screens/module_list_screen.dart';
import 'package:mbg_mobile/screens/venue/venue_screen.dart';
import 'package:mbg_mobile/screens/venue/venue_form_screen.dart';
import 'package:mbg_mobile/screens/venue/venue_detail_screen.dart';
import 'package:mbg_mobile/screens/venue/venue.dart';
import 'package:mbg_mobile/screens/venue/venue_service.dart';

/// Sesi tiruan untuk layar venue: [role] null berarti belum login.
AuthSession _venueSession(String? role) {
  final session = AuthSession(
    baseUrl: Uri.parse('https://example.com'),
    client: MockClient((_) async => http.Response('{}', 200)),
  );
  if (role != null) session.user = {'role': role};
  return session;
}

void main() {
  testWidgets('module list uses authenticated client', (tester) async {
    final requests = <http.Request>[];
    final session = AuthSession(
      baseUrl: Uri.parse('https://example.com'),
      client: MockClient((request) async {
        requests.add(request);
        if (request.url.path == '/api/auth/csrf/') {
          return http.Response(
            '{"csrfToken":"token"}',
            200,
            headers: {'set-cookie': 'csrftoken=token; Path=/'},
          );
        }
        if (request.url.path == '/api/auth/login/') {
          return http.Response(
            '{}',
            200,
            headers: {'set-cookie': 'sessionid=abc; Path=/'},
          );
        }
        if (request.url.path == '/api/auth/me/') {
          return http.Response('{}', 200);
        }
        return http.Response('[{"name":"Report"}]', 200);
      }),
    );
    await session.login('alice', 'secret');
    await tester.pumpWidget(
      MaterialApp(
        home: ModuleListScreen(
          title: 'Laporan',
          endpoint: Uri.parse('https://example.com/reports/'),
          session: session,
          buildItem: (_, item) => Text(item['name']),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Report'), findsOneWidget);
    expect(requests.last.headers['cookie'], contains('sessionid=abc'));
    expect(requests.last.headers['x-csrftoken'], 'token');
  });

  testWidgets('venue add form receives the screen service', (tester) async {
    final service = VenueService(
      client: MockClient((_) async => http.Response('[]', 200)),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: VenueScreen(service: service, session: _venueSession('donor')),
      ),
    );
    await tester.tap(find.text('Tambah venue'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<VenueFormScreen>(find.byType(VenueFormScreen)).service,
      same(service),
    );
  });

  testWidgets('venue detail and edit receive the screen service', (
    tester,
  ) async {
    final service = VenueService(
      client: MockClient(
        (_) async => http.Response(
          '[{"id":1,"nama":"Kantin","fakultas":"fasilkom","latitude":-6.36,"longitude":106.82}]',
          200,
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: VenueScreen(service: service, session: _venueSession('donor')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Detail').first);
    await tester.pumpAndSettle();
    expect(
      tester.widget<VenueDetailScreen>(find.byType(VenueDetailScreen)).service,
      same(service),
    );
    await tester.tap(find.text('Edit venue').first);
    await tester.pumpAndSettle();
    expect(
      tester.widget<VenueFormScreen>(find.byType(VenueFormScreen)).service,
      same(service),
    );
  });

  test(
    'venue writes and the address search proxy carry the session',
    () async {
      final seen = <http.Request>[];
      final session = AuthSession(
        baseUrl: Uri.parse('https://example.com'),
        client: MockClient((request) async {
          seen.add(request);
          if (request.url.path == '/api/auth/csrf/') {
            return http.Response(
              '{"csrfToken":"token"}',
              200,
              headers: {'set-cookie': 'csrftoken=token; Path=/'},
            );
          }
          if (request.url.path == '/api/auth/login/') {
            return http.Response(
              '{}',
              200,
              headers: {'set-cookie': 'sessionid=abc; Path=/'},
            );
          }
          if (request.url.path == '/api/auth/me/') {
            return http.Response('{}', 200);
          }
          if (request.url.path == '/venue/api/cari-alamat/') {
            return http.Response('{"hasil":[]}', 200);
          }
          if (request.method == 'DELETE') return http.Response('', 204);
          return http.Response(
            '{"id":1,"nama":"Kantin","fakultas":"fasilkom","latitude":-6.36,"longitude":106.82}',
            request.method == 'POST' ? 201 : 200,
          );
        }),
      );
      await session.login('alice', 'secret');
      final service = VenueService(
        client: session.moduleClient,
        endpoint: Uri.parse('https://example.com/venue/'),
      );
      const input = VenueInput(
        nama: 'Kantin',
        fakultas: 'fasilkom',
        latitude: -6.36,
        longitude: 106.82,
      );
      await service.createVenue(input);
      await service.updateVenue(1, input);
      await service.deleteVenue(1);
      await service.searchAddress('kampus');
      for (final request in seen.where(
        (r) => r.url.path.startsWith('/venue/'),
      )) {
        expect(request.headers['cookie'], contains('sessionid=abc'));
        expect(request.headers['x-csrftoken'], 'token');
      }
      // Pencarian alamat lewat proksi Django (satu origin), bukan Nominatim.
      expect(seen.last.url.path, '/venue/api/cari-alamat/');
      expect(seen.last.url.queryParameters['q'], 'kampus');
      expect(
        seen.where((r) => r.url.host == 'nominatim.openstreetmap.org'),
        isEmpty,
      );
    },
  );
}
