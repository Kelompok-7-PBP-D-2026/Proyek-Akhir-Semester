import 'package:flutter_test/flutter_test.dart';
import 'package:mbg_mobile/screens/klaim/klaim_masuk_screen.dart';
import 'package:flutter/material.dart';

import 'klaim_test_support.dart';

FakeKlaimServer donorServer() => FakeKlaimServer(
  role: 'donor',
  incoming: [
    incomingJson(id: 1, recipient: 'Rina Sari', status: 'pending'),
    incomingJson(
      id: 2,
      recipient: 'Dimas Pratama',
      portions: 1,
      status: 'pending',
    ),
    incomingJson(
      id: 3,
      recipient: 'Bima Ardi',
      food: 'Salad dan buah potong',
      status: 'expired',
    ),
    incomingJson(
      id: 4,
      recipient: 'Lia Hartono',
      food: 'Roti isi dan snack',
      portions: 3,
      status: 'picked_up',
    ),
  ],
);

Future<void> openVerifySheet(WidgetTester tester) async {
  await tester.tap(find.text('Setujui').first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('menampilkan ringkasan, chip, dan kartu klaim', (tester) async {
    final server = donorServer();
    await pumpApp(tester, KlaimMasukScreen(service: server.service));

    expect(find.text('DONOR'), findsOneWidget);
    expect(find.text('KLAIM MASUK'), findsOneWidget);

    // Kartu angka dari /incoming/stats/: 2 menunggu, 1 diambil, 1 tidak diambil.
    expect(find.text('menunggu'), findsOneWidget);
    expect(find.text('sudah diambil'), findsOneWidget);
    expect(find.text('tidak diambil'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    expect(find.text('Semua (4)'), findsOneWidget);
    expect(find.text('Menunggu (2)'), findsOneWidget);
    expect(find.text('Selesai (1)'), findsOneWidget);
    expect(find.text('Lewat batas (1)'), findsOneWidget);
    expect(find.text('Dibatalkan (0)'), findsOneWidget);

    expect(find.text('Rina Sari'), findsOneWidget);
    expect(find.text('RS'), findsOneWidget);
    expect(find.text('NPM 2506 xxxx'), findsNWidgets(4));
  });

  testWidgets(
    'Setujui untuk klaim menunggu, Hapus klaim untuk yang lewat batas',
    (tester) async {
      final server = donorServer();
      await pumpApp(tester, KlaimMasukScreen(service: server.service));

      expect(find.text('Setujui'), findsNWidgets(2));
      expect(find.text('Hapus klaim'), findsOneWidget);
      expect(find.text('Tolak'), findsNothing);
    },
  );

  testWidgets('chip filter menyaring klaim masuk', (tester) async {
    final server = donorServer();
    await pumpApp(tester, KlaimMasukScreen(service: server.service));

    await tester.tap(find.text('Lewat batas (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Bima Ardi'), findsOneWidget);
    expect(find.text('Rina Sari'), findsNothing);
  });

  testWidgets('kode salah menampilkan pesan di sheet dan sheet tetap terbuka', (
    tester,
  ) async {
    final server = donorServer();
    await pumpApp(tester, KlaimMasukScreen(service: server.service));

    await openVerifySheet(tester);
    expect(find.text('Verifikasi kode klaim'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'MBG-0000');
    await tester.tap(find.text('Verifikasi & setujui'));
    await tester.pumpAndSettle();

    expect(
      find.text('Kode tidak cocok. Periksa lagi dengan penerima.'),
      findsOneWidget,
    );
    expect(find.text('Verifikasi kode klaim'), findsOneWidget);
    expect(find.text('Selesai (1)'), findsOneWidget);
  });

  testWidgets('kode kosong tidak dikirim ke server', (tester) async {
    final server = donorServer();
    await pumpApp(tester, KlaimMasukScreen(service: server.service));

    await openVerifySheet(tester);
    await tester.tap(find.text('Verifikasi & setujui'));
    await tester.pumpAndSettle();

    expect(find.text('Isi kode ambil dulu.'), findsOneWidget);
    expect(server.requestsTo('POST', r'/verify/$'), isEmpty);
  });

  testWidgets('kode benar menyelesaikan klaim dan memperbarui daftar', (
    tester,
  ) async {
    final server = donorServer();
    await pumpApp(tester, KlaimMasukScreen(service: server.service));

    await openVerifySheet(tester);
    await tester.enterText(find.byType(TextField), 'mbg-7k2q');
    await tester.tap(find.text('Verifikasi & setujui'));
    await tester.pumpAndSettle();

    expect(find.text('Verifikasi kode klaim'), findsNothing);
    expect(
      find.text('Kode cocok. 2 porsi Nasi ayam bakar box sudah diserahkan.'),
      findsOneWidget,
    );
    expect(find.text('Menunggu (1)'), findsOneWidget);
    expect(find.text('Selesai (2)'), findsOneWidget);

    final call = server.requestsTo('POST', r'/klaim/api/incoming/1/verify/$');
    expect(call, hasLength(1));
    expect(call.single.body, contains('mbg-7k2q'));
  });

  testWidgets('Batal menutup sheet tanpa memanggil server', (tester) async {
    final server = donorServer();
    await pumpApp(tester, KlaimMasukScreen(service: server.service));

    await openVerifySheet(tester);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(find.text('Verifikasi kode klaim'), findsNothing);
    expect(server.requestsTo('POST', r'/verify/$'), isEmpty);
  });

  testWidgets('Hapus klaim meminta konfirmasi lalu menghapus', (tester) async {
    final server = donorServer();
    await pumpApp(tester, KlaimMasukScreen(service: server.service));

    await tester.tap(find.text('Hapus klaim'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus klaim ini?'), findsOneWidget);

    await tester.tap(find.text('Ya, hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Klaim berhasil dihapus.'), findsOneWidget);
    expect(find.text('Semua (3)'), findsOneWidget);
    expect(find.text('Bima Ardi'), findsNothing);
    expect(
      server.requestsTo('DELETE', r'/klaim/api/incoming/3/$'),
      hasLength(1),
    );
  });

  testWidgets('batal di konfirmasi hapus tidak menghapus apa pun', (
    tester,
  ) async {
    final server = donorServer();
    await pumpApp(tester, KlaimMasukScreen(service: server.service));

    await tester.tap(find.text('Hapus klaim'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(find.text('Bima Ardi'), findsOneWidget);
    expect(server.requestsTo('DELETE', r'/incoming/'), isEmpty);
  });

  testWidgets('menampilkan keadaan kosong', (tester) async {
    await pumpApp(
      tester,
      KlaimMasukScreen(service: FakeKlaimServer(role: 'donor').service),
    );

    expect(find.text('Belum ada klaim masuk.'), findsOneWidget);
  });

  testWidgets('menampilkan pesan bila belum login sebagai donor', (
    tester,
  ) async {
    final server = FakeKlaimServer(role: 'donor')..failStatus = 403;
    await pumpApp(tester, KlaimMasukScreen(service: server.service));

    expect(
      find.text('Masuk sebagai donor untuk melihat klaim masuk.'),
      findsOneWidget,
    );
    expect(find.text('Coba lagi'), findsOneWidget);
  });
}
