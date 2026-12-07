import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mbg_mobile/screens/klaim/klaim.dart';
import 'package:mbg_mobile/screens/klaim/klaim_form_screen.dart';

import 'klaim_test_support.dart';

/// Membuka form lewat tombol, seperti dari halaman Donasi, dan menyimpan
/// hasil yang dikembalikan form saat ditutup.
class _FormHarness {
  Claim? result;
  bool closed = false;

  Future<void> open(WidgetTester tester, FakeKlaimServer server) async {
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<Claim>(
                    MaterialPageRoute(
                      builder: (_) => KlaimFormScreen(
                        donationId: 1,
                        service: server.service,
                      ),
                    ),
                  );
                  closed = true;
                },
                child: const Text('buka form'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka form'));
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('menampilkan data donasi, slot, dan ringkasan', (tester) async {
    final server = FakeKlaimServer();
    await _FormHarness().open(tester, server);

    expect(find.text('KLAIM MAKANAN'), findsOneWidget);
    expect(find.text('Nasi ayam bakar box'), findsOneWidget);
    expect(find.text('26 porsi tersisa · BEM Fasilkom UI'), findsOneWidget);
    expect(find.text('Detail klaim'), findsOneWidget);
    expect(find.text('Maks. 3 porsi per klaim'), findsOneWidget);
    expect(find.text('7 Des 2026, 15.00'), findsWidgets);
    expect(find.text('Ringkasan'), findsOneWidget);
    expect(find.text('Lobi Gedung A'), findsOneWidget);
    expect(find.text('Kirim klaim'), findsOneWidget);
  });

  testWidgets('stepper dibatasi antara 1 dan batas maksimal', (tester) async {
    final server = FakeKlaimServer();
    await _FormHarness().open(tester, server);

    // Tombol kurang tidak turun di bawah 1.
    await tester.tap(find.byIcon(Icons.remove));
    await tester.pump();
    expect(find.text('1'), findsOneWidget);

    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();
    }
    // Batas server: max_portions = 3.
    expect(find.text('3'), findsOneWidget);
    expect(find.text('4'), findsNothing);
  });

  testWidgets('mengirim klaim dengan data yang dipilih lalu menutup form', (
    tester,
  ) async {
    final server = FakeKlaimServer();
    final harness = _FormHarness();
    await harness.open(tester, server);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Saya ambil bareng teman.');
    await tester.tap(find.text('Kirim klaim'));
    await tester.pumpAndSettle();

    final calls = server.requestsTo('POST', r'/klaim/api/claim/$');
    expect(calls, hasLength(1));
    final body = jsonDecode(calls.single.body) as Map<String, dynamic>;
    final firstSlot =
        (server.formInfo['slots'] as List).first as Map<String, dynamic>;
    expect(body['donation_id'], 1);
    expect(body['portions'], 2);
    expect(body['pickup_time'], firstSlot['value']);
    expect(body['note'], 'Saya ambil bareng teman.');

    expect(harness.closed, isTrue);
    expect(harness.result, isNotNull);
    expect(harness.result!.portions, 2);
    expect(find.text('KLAIM MAKANAN'), findsNothing);
    expect(
      find.text('Klaim terkirim. Tunjukkan kode ambil saat datang.'),
      findsOneWidget,
    );
  });

  testWidgets('catatan kosong tidak ikut dikirim', (tester) async {
    final server = FakeKlaimServer();
    await _FormHarness().open(tester, server);

    await tester.tap(find.text('Kirim klaim'));
    await tester.pumpAndSettle();

    final calls = server.requestsTo('POST', r'/klaim/api/claim/$');
    final body = jsonDecode(calls.single.body) as Map<String, dynamic>;
    expect(body.containsKey('note'), isFalse);
  });

  testWidgets('galat dari server ditampilkan dan form tetap terbuka', (
    tester,
  ) async {
    final server = FakeKlaimServer()
      ..createError = 'Porsi yang tersisa hanya 1.';
    final harness = _FormHarness();
    await harness.open(tester, server);

    await tester.tap(find.text('Kirim klaim'));
    await tester.pumpAndSettle();

    expect(find.text('Porsi yang tersisa hanya 1.'), findsOneWidget);
    expect(find.text('KLAIM MAKANAN'), findsOneWidget);
    expect(harness.closed, isFalse);
  });

  testWidgets('donasi yang tidak bisa diklaim menampilkan alasannya', (
    tester,
  ) async {
    final server = FakeKlaimServer()
      ..formInfo = formInfoJson(
        canClaim: false,
        blocker: 'Porsi donasi ini sudah habis.',
      );
    await _FormHarness().open(tester, server);

    expect(find.text('Porsi donasi ini sudah habis.'), findsOneWidget);
    expect(find.text('Detail klaim'), findsNothing);

    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Kirim klaim'),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('tombol Batal menutup form tanpa mengirim klaim', (tester) async {
    final server = FakeKlaimServer();
    final harness = _FormHarness();
    await harness.open(tester, server);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(harness.closed, isTrue);
    expect(harness.result, isNull);
    expect(server.requestsTo('POST', r'/klaim/api/claim/$'), isEmpty);
  });

  testWidgets('belum login menampilkan pesan dan bisa dicoba lagi', (
    tester,
  ) async {
    final server = FakeKlaimServer()..failStatus = 403;
    await _FormHarness().open(tester, server);

    expect(find.text('Masuk dulu untuk mengklaim makanan.'), findsOneWidget);

    server.failStatus = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Kirim klaim'), findsOneWidget);
  });
}
