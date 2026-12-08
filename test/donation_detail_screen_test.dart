import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mbg_mobile/screens/donasi/donation_detail_screen.dart';
import 'package:mbg_mobile/screens/donasi/donation_service.dart';

void main() {
  testWidgets('detail retries failed request and shows the returned donation', (
    tester,
  ) async {
    var calls = 0;
    final service = DonationService(
      client: MockClient((request) async {
        expect(request.url.path, endsWith('/donasi/api/donasi/7/'));
        calls++;
        if (calls == 1) return http.Response('', 503);
        return http.Response(
          '{"id":7,"nama":"Nasi ayam","jumlah_porsi":12,"lokasi":"Fasilkom UI","waktu_tersedia":"2026-12-05T08:00:00+07:00","waktu_akhir_pengambilan":"2026-12-05T11:00:00+07:00","status":"tersedia","status_tampilan":"Tersedia","catatan":"Bawa wadah"}',
          200,
        );
      }),
    );
    await tester.pumpWidget(
      MaterialApp(home: DonationDetailScreen(id: 7, service: service)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Detail donasi belum dapat dimuat.'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Nasi ayam'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('porsi tersisa'), findsOneWidget);
    expect(find.text('Bawa wadah'), findsOneWidget);
    expect(find.text('05/12/2026, 11:00 WIB'), findsOneWidget);
  });

  testWidgets('detail displays donor and portion data from API', (
    tester,
  ) async {
    final service = DonationService(
      client: MockClient(
        (_) async => http.Response(
          '{"id":7,"nama":"Nasi ayam","jumlah_porsi":15,"total_porsi":20,"porsi_diklaim":5,"nama_donor":"Donor Uji","jenis_donor":"Panitia Acara","lokasi":"Fasilkom UI","waktu_tersedia":"2027-01-01T02:00:00Z","waktu_akhir_pengambilan":"2027-01-01T04:00:00Z","status":"tersedia","status_tampilan":"Tersedia"}',
          200,
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(home: DonationDetailScreen(id: 7, service: service)),
    );
    await tester.pumpAndSettle();
    expect(find.text('20'), findsOneWidget);
    expect(find.text('15'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Donor Uji'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Donor Uji'), findsOneWidget);
    expect(find.text('Panitia Acara'), findsOneWidget);
  });
}
