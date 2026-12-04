import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mbg_mobile/screens/donasi/donasi_screen.dart';
import 'package:mbg_mobile/screens/donasi/donation_service.dart';
import 'package:mbg_mobile/screens/venue/venue_service.dart';

void main() {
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
