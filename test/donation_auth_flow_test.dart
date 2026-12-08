import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mbg_mobile/auth/auth_session.dart';
import 'package:mbg_mobile/screens/donasi/donasi_screen.dart';
import 'package:mbg_mobile/screens/donasi/donation_service.dart';
import 'package:mbg_mobile/screens/donasi/donation_detail_screen.dart';
import 'package:mbg_mobile/screens/klaim/klaim_form_screen.dart';
import 'package:mbg_mobile/screens/venue/venue_service.dart';

void main() {
  final item = {
    'id': 7,
    'nama': 'Nasi uji',
    'jumlah_porsi': 5,
    'lokasi': 'Fasilkom UI',
    'waktu_tersedia': '2027-01-01T02:00:00Z',
    'waktu_akhir_pengambilan': '2027-01-01T04:00:00Z',
    'status': 'tersedia',
    'status_tampilan': 'Tersedia',
    'can_edit': true,
    'jumlah_klaim_aktif': 3,
  };
  VenueService venues() =>
      VenueService(client: MockClient((_) async => http.Response('[]', 200)));

  testWidgets(
    'donor sees own list and deletes own donation after confirmation',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var deleted = false;
      var mineRequested = false;
      final client = MockClient((request) async {
        if (request.url.path == '/api/auth/csrf/') {
          return http.Response('{"csrfToken":"local-test"}', 200);
        }
        expect(request.headers['X-CSRFToken'], 'local-test');
        if (request.method == 'DELETE') {
          deleted = true;
          return http.Response('', 204);
        }
        if (request.url.queryParameters['mine'] == '1') mineRequested = true;
        if (request.url.path.endsWith('/7/')) {
          return http.Response(jsonEncode(item), 200);
        }
        return http.Response(jsonEncode(deleted ? [] : [item]), 200);
      });
      final session = AuthSession(client: client)..user = {'role': 'donor'};
      await session.csrf();
      final service = DonationService(client: session.moduleClient);
      await tester.pumpWidget(
        MaterialApp(
          home: DonasiScreen(
            session: session,
            service: service,
            venueService: venues(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Buat donasi'), findsOneWidget);
      expect(find.text('Klaim'), findsNothing);
      final chip = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'Donasi saya'),
      );
      expect(chip.shape, isA<StadiumBorder>());
      expect(chip.showCheckmark, isFalse);
      await tester.tap(find.text('Donasi saya'));
      await tester.pumpAndSettle();
      expect(mineRequested, true);
      await tester.tap(find.text('Nasi uji'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(find.text('Edit donasi'), findsOneWidget);
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(deleted, false);
      expect(
        find.text(
          '"Nasi uji" akan hilang dari daftar dan tidak bisa dikembalikan.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Ada 3 klaim aktif yang ikut dibatalkan.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Ya, hapus'));
      await tester.pumpAndSettle();
      expect(deleted, true);
      expect(find.text('Belum ada donasi di sini'), findsOneWidget);
    },
  );

  testWidgets('recipient cannot see donor actions', (tester) async {
    final session = AuthSession(
      client: MockClient((_) async => http.Response('{}', 200)),
    )..user = {'role': 'penerima'};
    final service = DonationService(
      client: MockClient(
        (request) async => http.Response(
          jsonEncode(request.url.path.endsWith('/7/') ? item : [item]),
          200,
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: DonasiScreen(
          session: session,
          service: service,
          venueService: venues(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Buat donasi'), findsNothing);
    expect(find.text('Donasi saya'), findsNothing);
    await tester.ensureVisible(find.text('Nasi uji'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nasi uji'));
    await tester.pumpAndSettle();
    expect(find.text('Edit donasi'), findsNothing);
    expect(find.text('Hapus'), findsNothing);
  });

  testWidgets(
    'another donor cannot edit donation when server denies ownership',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final session = AuthSession(
        client: MockClient((_) async => http.Response('{}', 200)),
      )..user = {'role': 'donor'};
      final otherItem = {...item, 'can_edit': false};
      final service = DonationService(
        client: MockClient(
          (request) async => http.Response(
            jsonEncode(
              request.url.path.endsWith('/7/') ? otherItem : [otherItem],
            ),
            200,
          ),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: DonasiScreen(
            session: session,
            service: service,
            venueService: venues(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Buat donasi'), findsOneWidget);
      await tester.tap(find.text('Nasi uji'));
      await tester.pumpAndSettle();
      expect(find.text('Edit donasi'), findsNothing);
      expect(find.text('Hapus'), findsNothing);
    },
  );

  testWidgets('recipient opens claim form directly from the card', (
    tester,
  ) async {
    final session = AuthSession(
      client: MockClient((_) async => http.Response('{}', 200)),
    )..user = {'role': 'penerima'};
    final available = {
      ...item,
      'waktu_akhir_pengambilan': '2099-01-01T04:00:00Z',
    };
    final service = DonationService(
      client: MockClient(
        (request) async => http.Response(
          jsonEncode(
            request.url.path.endsWith('/7/') ? available : [available],
          ),
          200,
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: DonasiScreen(
          session: session,
          service: service,
          venueService: venues(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Klaim'), findsOneWidget);
    expect(find.text('Lihat detail'), findsNothing);
    await tester.ensureVisible(find.text('Klaim'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Klaim'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<KlaimFormScreen>(find.byType(KlaimFormScreen)).donationId,
      7,
    );
    expect(find.byType(DonationDetailScreen), findsNothing);
  });

  testWidgets('recipient cannot claim an unavailable donation', (tester) async {
    final session = AuthSession(
      client: MockClient((_) async => http.Response('{}', 200)),
    )..user = {'role': 'penerima'};
    final unavailable = {
      ...item,
      'jumlah_porsi': 0,
      'waktu_akhir_pengambilan': '2099-01-01T04:00:00Z',
    };
    final service = DonationService(
      client: MockClient(
        (request) async => http.Response(
          jsonEncode(
            request.url.path.endsWith('/7/') ? unavailable : [unavailable],
          ),
          200,
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: DonasiScreen(
          session: session,
          service: service,
          venueService: venues(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Klaim'),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('donor can scroll the last card above the create button', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final session = AuthSession(
      client: MockClient((_) async => http.Response('{}', 200)),
    )..user = {'role': 'donor'};
    final service = DonationService(
      client: MockClient(
        (request) async => http.Response(
          jsonEncode(request.url.path.endsWith('/7/') ? item : [item]),
          200,
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: DonasiScreen(
          session: session,
          service: service,
          venueService: venues(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    final detailButton = find.text('Lihat detail');
    expect(
      tester.getCenter(detailButton).dy,
      lessThan(tester.getTopLeft(find.byType(FloatingActionButton)).dy),
    );
    await tester.tap(detailButton);
    await tester.pumpAndSettle();
    expect(find.byType(DonationDetailScreen), findsOneWidget);
  });
}
