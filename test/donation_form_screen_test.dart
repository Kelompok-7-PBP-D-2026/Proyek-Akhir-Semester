import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mbg_mobile/screens/donasi/donation.dart';
import 'package:mbg_mobile/screens/donasi/donation_form_screen.dart';
import 'package:mbg_mobile/screens/donasi/donation_service.dart';
import 'package:mbg_mobile/screens/venue/venue_service.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  testWidgets('form remains scrollable with a small screen and keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    final venues = VenueService(
      client: MockClient((_) async => http.Response('[]', 200)),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: DonationFormScreen(venueService: venues, onSubmit: (_) async {}),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Nasi uji');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Simpan donasi'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Simpan donasi'), findsOneWidget);
  });
  testWidgets('server validation errors stay visible and keep the form open', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime.now().toUtc();
    final item = Donation(
      id: 1,
      name: 'Roti',
      portionCount: 2,
      location: 'Fasilkom UI',
      availableAt: now.add(const Duration(hours: 1)),
      pickupEndsAt: now.add(const Duration(hours: 2)),
      status: 'tersedia',
      statusLabel: 'Tersedia',
    );
    final venueService = VenueService(
      client: MockClient(
        (_) async => http.Response(
          '[{"id":1,"nama":"Fasilkom UI","fakultas":"fasilkom","latitude":"-6.3","longitude":"106.8"}]',
          200,
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: DonationFormScreen(
          initial: item,
          venueService: venueService,
          onSubmit: (_) async => throw const DonationWriteException(400, {
            'nama': ['Nama tidak valid.'],
          }),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan donasi'));
    await tester.pumpAndSettle();
    expect(find.text('Nama tidak valid.'), findsOneWidget);
    expect(find.text('EDIT DONASI'), findsOneWidget);
  });
  testWidgets('photo picker rejects invalid file and accepts PNG', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var valid = false;
    final png = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/aWQAAAAASUVORK5CYII=',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: DonationFormScreen(
          venueService: VenueService(
            client: MockClient((_) async => http.Response('[]', 200)),
          ),
          onSubmit: (_) async {},
          pickPhoto: () async => XFile.fromData(
            valid ? png : Uint8List.fromList([1, 2, 3]),
            name: 'photo.png',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah foto makanan'));
    await tester.pumpAndSettle();
    expect(find.text('Gunakan foto JPG atau PNG.'), findsOneWidget);
    valid = true;
    await tester.tap(find.text('Tambah foto makanan'));
    await tester.pumpAndSettle();
    expect(find.text('Ganti foto makanan'), findsOneWidget);
    expect(find.text('Hapus foto pilihan'), findsOneWidget);
  });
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
    expect(find.text('Jumlah porsi wajib diisi.'), findsOneWidget);
    expect(find.text('Pilih waktu mulai.'), findsOneWidget);
    expect(submitted, false);
  });

  // Tiap nilai yang tidak valid harus memberi alasan spesifik dan tidak submit.
  for (final entry in {
    '-': 'Masukkan jumlah porsi berupa angka bulat.',
    '-1': 'Jumlah porsi minimal 1.',
    '0': 'Jumlah porsi minimal 1.',
    '2147483648': 'Jumlah porsi melebihi maksimal 2.147.483.647.',
  }.entries) {
    testWidgets('portion input ${entry.key} explains the invalid value', (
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
      await tester.enterText(find.byType(TextFormField).at(1), entry.key);
      await tester.ensureVisible(find.text('Simpan donasi'));
      await tester.tap(find.text('Simpan donasi'));
      await tester.pumpAndSettle();
      expect(find.text(entry.value), findsOneWidget);
      expect(submitted, false);
    });
  }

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

  testWidgets('form handles larger text on a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: DonationFormScreen(
          venueService: venues(),
          onSubmit: (_) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Simpan donasi'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
