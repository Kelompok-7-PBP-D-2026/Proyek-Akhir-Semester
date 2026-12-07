import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mbg_mobile/screens/klaim/klaim_detail_screen.dart';

import 'klaim_test_support.dart';

void main() {
  testWidgets('menampilkan kode ambil, status, rincian, dan lokasi', (
    tester,
  ) async {
    final server = FakeKlaimServer(claims: [claimJson(id: 1)]);
    await pumpApp(
      tester,
      KlaimDetailScreen(claimId: 1, service: server.service),
    );

    expect(find.text('Detail klaim'), findsOneWidget);
    expect(find.text('KODE AMBIL'), findsOneWidget);
    expect(find.text('MBG-7K2Q'), findsOneWidget);
    expect(find.text('Menunggu'), findsOneWidget);

    expect(find.text('Status klaim'), findsOneWidget);
    expect(find.text('Klaim dikirim'), findsOneWidget);
    expect(find.text('Menunggu kamu datang'), findsOneWidget);

    expect(find.text('Rincian'), findsOneWidget);
    expect(find.text('2 porsi'), findsOneWidget);
    expect(find.text('BEM Fasilkom UI'), findsOneWidget);

    expect(find.text('Lokasi pengambilan'), findsOneWidget);
    expect(find.text('Lobi Gedung A'), findsOneWidget);
    expect(find.text('Batalkan klaim'), findsOneWidget);
  });

  testWidgets('tanpa koordinat venue peta diganti keterangan', (tester) async {
    final server = FakeKlaimServer(claims: [claimJson(id: 1)]);
    await pumpApp(
      tester,
      KlaimDetailScreen(claimId: 1, service: server.service),
    );

    expect(find.text('Peta belum tersedia untuk lokasi ini.'), findsOneWidget);
    expect(find.text('Lihat rute'), findsNothing);
  });

  testWidgets('menyalin kode ambil ke clipboard', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    final server = FakeKlaimServer(claims: [claimJson(id: 1)]);
    await pumpApp(
      tester,
      KlaimDetailScreen(claimId: 1, service: server.service),
    );

    await tester.tap(find.byIcon(Icons.copy_outlined));
    await tester.pumpAndSettle();

    expect(copied, 'MBG-7K2Q');
    expect(find.text('Kode ambil disalin.'), findsOneWidget);
  });

  testWidgets('membatalkan klaim lewat sheet konfirmasi', (tester) async {
    final server = FakeKlaimServer(claims: [claimJson(id: 1)]);
    await pumpApp(
      tester,
      KlaimDetailScreen(claimId: 1, service: server.service),
    );

    await tester.tap(find.text('Batalkan klaim'));
    await tester.pumpAndSettle();
    expect(find.text('Batalkan klaim ini?'), findsOneWidget);

    await tester.tap(find.text('Ya, batalkan'));
    await tester.pumpAndSettle();

    expect(find.text('Klaim berhasil dibatalkan.'), findsOneWidget);
    expect(find.text('Dibatalkan'), findsOneWidget);
    expect(find.text('Klaim dibatalkan pengguna'), findsOneWidget);
    expect(find.text('Batalkan klaim'), findsNothing);
    expect(find.text('MBG-7K2Q'), findsNothing);
    expect(
      server.requestsTo('POST', r'/klaim/api/claim/1/cancel/$'),
      hasLength(1),
    );
  });

  testWidgets('Batal di sheet tidak membatalkan klaim', (tester) async {
    final server = FakeKlaimServer(claims: [claimJson(id: 1)]);
    await pumpApp(
      tester,
      KlaimDetailScreen(claimId: 1, service: server.service),
    );

    await tester.tap(find.text('Batalkan klaim'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(find.text('Batalkan klaim ini?'), findsNothing);
    expect(find.text('Batalkan klaim'), findsOneWidget);
    expect(server.requestsTo('POST', r'/cancel/$'), isEmpty);
  });

  testWidgets('gagal membatalkan menampilkan pesan dari server', (
    tester,
  ) async {
    final server = FakeKlaimServer(claims: [claimJson(id: 1)])
      ..cancelError = 'Klaim ini sudah kedaluwarsa.';
    await pumpApp(
      tester,
      KlaimDetailScreen(claimId: 1, service: server.service),
    );

    await tester.tap(find.text('Batalkan klaim'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya, batalkan'));
    await tester.pumpAndSettle();

    expect(find.text('Klaim ini sudah kedaluwarsa.'), findsOneWidget);
    expect(find.text('Batalkan klaim'), findsOneWidget);
  });

  testWidgets('klaim yang sudah diambil tidak bisa dibatalkan', (tester) async {
    final server = FakeKlaimServer(
      claims: [claimJson(id: 1, status: 'picked_up')],
    );
    await pumpApp(
      tester,
      KlaimDetailScreen(claimId: 1, service: server.service),
    );

    expect(find.text('Sudah diambil'), findsOneWidget);
    expect(find.text('Batalkan klaim'), findsNothing);
    expect(find.text('MBG-7K2Q'), findsNothing);
    expect(find.textContaining('Makanan sudah diambil'), findsWidgets);
  });

  testWidgets('klaim kedaluwarsa menjelaskan kode tidak berlaku lagi', (
    tester,
  ) async {
    final server = FakeKlaimServer(
      claims: [claimJson(id: 1, status: 'expired')],
    );
    await pumpApp(
      tester,
      KlaimDetailScreen(claimId: 1, service: server.service),
    );

    expect(find.text('Kedaluwarsa'), findsOneWidget);
    expect(
      find.textContaining('Kode ambil tidak berlaku lagi'),
      findsOneWidget,
    );
    expect(find.text('Batalkan klaim'), findsNothing);
  });

  testWidgets('menampilkan galat dan bisa dicoba lagi', (tester) async {
    final server = FakeKlaimServer(claims: [claimJson(id: 1)])
      ..failStatus = 500;
    await pumpApp(
      tester,
      KlaimDetailScreen(claimId: 1, service: server.service),
    );

    expect(find.text('Detail klaim belum dapat dimuat.'), findsOneWidget);

    server.failStatus = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('MBG-7K2Q'), findsOneWidget);
  });
}
