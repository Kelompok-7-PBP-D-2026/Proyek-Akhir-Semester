import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mbg_mobile/screens/klaim/klaim_saya_screen.dart';

import 'klaim_test_support.dart';

FakeKlaimServer serverWithClaims() => FakeKlaimServer(
  claims: [
    claimJson(id: 1, food: 'Nasi ayam bakar box', status: 'pending'),
    claimJson(
      id: 2,
      food: 'Salad dan buah potong',
      donor: 'FEB UI',
      status: 'picked_up',
    ),
    claimJson(
      id: 3,
      food: 'Nasi goreng kantin',
      donor: 'Kantin Teknik',
      status: 'cancelled',
    ),
  ],
);

void main() {
  testWidgets('menampilkan klaim dan jumlah di chip filter', (tester) async {
    final server = serverWithClaims();
    await pumpApp(tester, KlaimSayaScreen(service: server.service));

    expect(find.text('KLAIM SAYA'), findsOneWidget);
    expect(find.text('Semua (3)'), findsOneWidget);
    expect(find.text('Menunggu (1)'), findsOneWidget);
    expect(find.text('Sudah diambil (1)'), findsOneWidget);
    expect(find.text('Dibatalkan (1)'), findsOneWidget);
    expect(find.text('Kedaluwarsa (0)'), findsOneWidget);

    expect(find.text('Nasi ayam bakar box'), findsOneWidget);
    expect(find.text('Salad dan buah potong'), findsOneWidget);
    expect(find.text('Nasi goreng kantin'), findsOneWidget);
  });

  testWidgets('tombol Lihat Detail hanya untuk klaim yang menunggu', (
    tester,
  ) async {
    final server = serverWithClaims();
    await pumpApp(tester, KlaimSayaScreen(service: server.service));

    expect(find.text('Lihat Detail'), findsOneWidget);
    expect(find.text('Tidak ada aksi'), findsNWidgets(2));
  });

  testWidgets('memuat semua klaim sekaligus (page_size 50)', (tester) async {
    final server = serverWithClaims();
    await pumpApp(tester, KlaimSayaScreen(service: server.service));

    final calls = server.requestsTo('GET', r'/klaim/api/claim/$');
    expect(calls, hasLength(1));
    expect(calls.single.url.queryParameters['page_size'], '50');
  });

  testWidgets('chip filter menyaring daftar', (tester) async {
    final server = serverWithClaims();
    await pumpApp(tester, KlaimSayaScreen(service: server.service));

    await tester.tap(find.text('Menunggu (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Nasi ayam bakar box'), findsOneWidget);
    expect(find.text('Salad dan buah potong'), findsNothing);
    expect(find.text('Nasi goreng kantin'), findsNothing);

    await tester.tap(find.text('Semua (3)'));
    await tester.pumpAndSettle();

    expect(find.text('Salad dan buah potong'), findsOneWidget);
  });

  testWidgets('menampilkan keadaan kosong', (tester) async {
    await pumpApp(tester, KlaimSayaScreen(service: FakeKlaimServer().service));

    expect(find.text('Belum ada klaim'), findsOneWidget);
  });

  testWidgets('menampilkan pesan masuk dulu, lalu pulih saat coba lagi', (
    tester,
  ) async {
    final server = FakeKlaimServer(claims: [claimJson(id: 1)])
      ..failStatus = 403;
    await pumpApp(tester, KlaimSayaScreen(service: server.service));

    expect(find.text('Masuk dulu untuk melihat klaim.'), findsOneWidget);
    expect(find.text('Nasi ayam bakar box'), findsNothing);

    server.failStatus = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Nasi ayam bakar box'), findsOneWidget);
  });

  testWidgets(
    'galat server selain 401/403 menampilkan klaim belum dapat dimuat',
    (tester) async {
      final server = FakeKlaimServer()
        ..failStatus = 500
        ..failDetail = 'Terjadi kesalahan.';
      await pumpApp(tester, KlaimSayaScreen(service: server.service));

      expect(find.text('Klaim belum dapat dimuat.'), findsOneWidget);
      expect(find.text('Terjadi kesalahan.'), findsOneWidget);
    },
  );

  testWidgets(
    'membuka detail lalu daftar ikut diperbarui setelah klaim dibatalkan',
    (tester) async {
      final server = FakeKlaimServer(
        claims: [
          claimJson(id: 1, status: 'pending'),
          claimJson(id: 3, food: 'Nasi goreng kantin', status: 'cancelled'),
        ],
      );
      await pumpApp(tester, KlaimSayaScreen(service: server.service));
      expect(find.text('Menunggu (1)'), findsOneWidget);
      expect(find.text('Dibatalkan (1)'), findsOneWidget);

      await tester.tap(find.text('Lihat Detail'));
      await tester.pumpAndSettle();
      expect(find.text('Detail klaim'), findsOneWidget);

      await tester.tap(find.text('Batalkan klaim'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ya, batalkan'));
      await tester.pumpAndSettle();
      expect(find.text('Klaim berhasil dibatalkan.'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();

      expect(find.text('Detail klaim'), findsNothing);
      expect(find.text('Menunggu (0)'), findsOneWidget);
      expect(find.text('Dibatalkan (2)'), findsOneWidget);
    },
  );

  testWidgets('tombol Cari Makanan muncul saat kosong dan memanggil callback', (
    tester,
  ) async {
    var tapped = false;
    await pumpApp(
      tester,
      KlaimSayaScreen(
        service: FakeKlaimServer().service,
        onFindFood: () => tapped = true,
      ),
    );

    expect(find.text('Cari Makanan'), findsOneWidget);
    await tester.tap(find.text('Cari Makanan'));
    expect(tapped, isTrue);
  });

  testWidgets('tombol Cari Makanan tidak muncul bila sudah ada klaim', (
    tester,
  ) async {
    final server = serverWithClaims();
    await pumpApp(
      tester,
      KlaimSayaScreen(service: server.service, onFindFood: () {}),
    );

    expect(find.text('Cari Makanan'), findsNothing);
  });
}
