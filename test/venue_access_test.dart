import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mbg_mobile/auth/auth_session.dart';
import 'package:mbg_mobile/screens/venue/venue_permissions.dart';
import 'package:mbg_mobile/screens/venue/venue_screen.dart';
import 'package:mbg_mobile/screens/venue/venue_service.dart';

AuthSession _session(String? role) {
  final session = AuthSession(
    baseUrl: Uri.parse('https://example.com'),
    client: MockClient((_) async => http.Response('{}', 200)),
  );
  if (role != null) session.user = {'role': role};
  return session;
}

VenueService _service(String body) {
  return VenueService(
    client: MockClient((_) async => http.Response(body, 200)),
  );
}

const _oneVenue =
    '[{"id":1,"nama":"Kantin","fakultas":"fasilkom","latitude":-6.36,"longitude":106.82}]';

void main() {
  group('canManageVenues', () {
    test('belum login tidak boleh', () {
      expect(canManageVenues(null), isFalse);
    });

    test('donor boleh, penerima tidak', () {
      expect(canManageVenues({'role': 'donor'}), isTrue);
      expect(canManageVenues({'role': 'penerima'}), isFalse);
    });

    test('admin (role kosong atau is_staff) boleh', () {
      expect(canManageVenues({'role': null}), isTrue);
      expect(canManageVenues({'role': 'penerima', 'is_staff': true}), isTrue);
    });
  });

  group('VenueScreen sesuai peran', () {
    testWidgets('tamu tidak melihat tombol Tambah venue', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: VenueScreen(service: _service('[]'), session: _session(null)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Belum ada venue'), findsOneWidget);
      expect(find.text('Tambah venue'), findsNothing);
    });

    testWidgets('penerima tidak melihat tombol Tambah venue', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: VenueScreen(
            service: _service('[]'),
            session: _session('penerima'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tambah venue'), findsNothing);
    });

    testWidgets('donor melihat tombol Tambah venue', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: VenueScreen(
            service: _service('[]'),
            session: _session('donor'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tambah venue'), findsWidgets);
    });

    testWidgets('tombol kelola muncul setelah login', (tester) async {
      final session = AuthSession(
        baseUrl: Uri.parse('https://example.com'),
        client: MockClient((request) async {
          if (request.url.path == '/api/auth/me/') {
            return http.Response('{"role":"donor"}', 200);
          }
          return http.Response('{}', 200);
        }),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: VenueScreen(service: _service('[]'), session: session),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Tambah venue'), findsNothing);

      await session.refresh();
      await tester.pumpAndSettle();

      expect(find.text('Tambah venue'), findsWidgets);
    });

    testWidgets('tamu melihat detail tanpa tombol Edit dan Hapus', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: VenueScreen(
            service: _service(_oneVenue),
            session: _session(null),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Daftar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Detail').first);
      await tester.pumpAndSettle();

      expect(find.text('Informasi venue'), findsOneWidget);
      expect(find.text('Edit venue'), findsNothing);
      expect(find.text('Hapus'), findsNothing);
    });
  });
}
