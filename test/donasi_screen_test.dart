import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mbg_mobile/screens/donasi/donasi_screen.dart';
import 'package:mbg_mobile/screens/donasi/donation_service.dart';
import 'package:mbg_mobile/screens/venue/venue_service.dart';

void main() {
  testWidgets('failed requests show a friendly message and can be retried', (
    tester,
  ) async {
    var attempts = 0;
    final service = DonationService(
      client: MockClient((_) async {
        attempts++;
        if (attempts == 1) {
          throw http.ClientException(
            'detail teknis rahasia',
            Uri.parse('https://example.com'),
          );
        }
        return http.Response('[]', 200);
      }),
    );
    final venues = VenueService(
      client: MockClient((_) async => http.Response('[]', 200)),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: DonasiScreen(service: service, venueService: venues),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Periksa koneksi internet dan coba lagi sebentar.'),
      findsOneWidget,
    );
    expect(find.textContaining('detail teknis rahasia'), findsNothing);
    await tester.ensureVisible(find.text('Coba lagi').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coba lagi').last);
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text('Belum ada donasi di sini'), findsOneWidget);
  });

  for (final size in [const Size(320, 700), const Size(800, 1000)]) {
    testWidgets('donation card displays API data at width ${size.width}', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final service = DonationService(
        client: MockClient(
          (_) async => http.Response(
            '[{"id":7,"nama":"Nasi ayam","jumlah_porsi":12,"lokasi":"Fasilkom UI","waktu_tersedia":"2026-12-05T08:00:00+07:00","waktu_akhir_pengambilan":"2026-12-05T11:00:00+07:00","status":"tersedia","status_tampilan":"Tersedia","foto_url":null}]',
            200,
          ),
        ),
      );
      final venues = VenueService(
        client: MockClient((_) async => http.Response('[]', 200)),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: DonasiScreen(service: service, venueService: venues),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Nasi ayam'));
      await tester.pumpAndSettle();
      expect(find.text('12 porsi · Fasilkom UI'), findsOneWidget);
      expect(find.text('Sebelum 05/12, 11:00 WIB'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in [const Size(320, 700), const Size(800, 1000)]) {
    testWidgets('empty list fits width ${size.width}', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final service = DonationService(
        client: MockClient((_) async => http.Response('[]', 200)),
      );
      final venues = VenueService(
        client: MockClient((_) async => http.Response('[]', 200)),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: DonasiScreen(service: service, venueService: venues),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'venue selection filters the list and reset clears the selection',
    (tester) async {
      final requests = <Uri>[];
      final service = DonationService(
        client: MockClient((request) async {
          requests.add(request.url);
          return http.Response('[]', 200);
        }),
      );
      final venues = VenueService(
        client: MockClient(
          (_) async => http.Response(
            '[{"id":1,"nama":"Fasilkom UI","fakultas":"fasilkom","latitude":"-6.3","longitude":"106.8"}]',
            200,
          ),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: DonasiScreen(service: service, venueService: venues),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Semua lokasi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fasilkom UI').last);
      await tester.pumpAndSettle();
      expect(requests.last.queryParameters['lokasi'], 'Fasilkom UI');
      await tester.ensureVisible(find.text('Lihat semua donasi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lihat semua donasi'));
      await tester.pumpAndSettle();
      expect(requests.last.queryParameters, isEmpty);
      expect(find.text('Semua lokasi'), findsOneWidget);
    },
  );

  testWidgets('empty state clears search and time filters', (tester) async {
    final requests = <Uri>[];
    final service = DonationService(
      client: MockClient((request) async {
        requests.add(request.url);
        return http.Response('[]', 200);
      }),
    );
    final venues = VenueService(
      client: MockClient((_) async => http.Response('[]', 200)),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: DonasiScreen(service: service, venueService: venues),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Belum ada donasi di sini'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'nasi');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters['q'], 'nasi');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Lihat semua donasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lihat semua donasi'));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters, isEmpty);
    expect(find.text('nasi'), findsNothing);
  });
}
