import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mbg_mobile/screens/donasi/donation.dart';
import 'package:mbg_mobile/screens/donasi/donation_form_screen.dart';
import 'package:mbg_mobile/screens/venue/venue_service.dart';

void main() {
  VenueService venues() => VenueService(
    client: MockClient(
      (_) async => http.Response(
        '[{"id":1,"nama":"Fasilkom UI","fakultas":"fasilkom","latitude":"-6.3","longitude":"106.8"}]',
        200,
      ),
    ),
  );

  testWidgets('new donation requires name, positive portions and times', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var submitted = false;
    await tester.pumpWidget(
      MaterialApp(
        home: DonationFormScreen(
          venueService: venues(),
          onSubmit: (_) async {
            submitted = true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Simpan donasi'));
    await tester.tap(find.text('Simpan donasi'));
    await tester.pumpAndSettle();
    expect(find.text('Nama makanan wajib diisi.'), findsOneWidget);
    expect(find.text('Masukkan porsi 1–2.147.483.647.'), findsOneWidget);
    expect(find.text('Pilih waktu mulai.'), findsOneWidget);
    expect(submitted, false);
  });

  testWidgets('editing can submit zero remaining portions', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime.now().toUtc();
    final item = Donation(
      id: 1,
      name: 'Roti',
      portionCount: 0,
      location: 'Fasilkom UI',
      availableAt: now.add(const Duration(hours: 1)),
      pickupEndsAt: now.add(const Duration(hours: 2)),
      status: 'habis',
      statusLabel: 'Habis',
    );
    DonationFormInput? captured;
    await tester.pumpWidget(
      MaterialApp(
        home: DonationFormScreen(
          initial: item,
          venueService: venues(),
          onSubmit: (value) async {
            captured = value;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Simpan donasi'));
    await tester.tap(find.text('Simpan donasi'));
    await tester.pumpAndSettle();
    expect(captured?.portions, 0);
    expect(captured?.location, 'Fasilkom UI');
  });
}
