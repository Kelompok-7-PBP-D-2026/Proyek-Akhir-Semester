import 'package:flutter_test/flutter_test.dart';
import 'package:mbg_mobile/screens/klaim/klaim_screen.dart';

import 'klaim_test_support.dart';

void main() {
  testWidgets('penerima melihat Klaim Saya', (tester) async {
    final server = FakeKlaimServer(
      role: 'penerima',
      claims: [claimJson(id: 1)],
    );
    await pumpApp(tester, KlaimScreen(service: server.service));

    expect(find.text('KLAIM SAYA'), findsOneWidget);
    expect(find.text('KLAIM MASUK'), findsNothing);
    expect(find.text('Nasi ayam bakar box'), findsOneWidget);
  });

  testWidgets('donor melihat Klaim Masuk', (tester) async {
    final server = FakeKlaimServer(
      role: 'donor',
      incoming: [incomingJson(id: 1, recipient: 'Rina Sari')],
    );
    await pumpApp(tester, KlaimScreen(service: server.service));

    expect(find.text('KLAIM MASUK'), findsOneWidget);
    expect(find.text('KLAIM SAYA'), findsNothing);
    expect(find.text('Rina Sari'), findsOneWidget);
  });

  testWidgets('akun tanpa profil diminta melengkapi profil', (tester) async {
    final server = FakeKlaimServer(role: null);
    await pumpApp(tester, KlaimScreen(service: server.service));

    expect(
      find.text(
        'Lengkapi profil donor atau penerima dulu untuk memakai fitur klaim.',
      ),
      findsOneWidget,
    );
    expect(find.text('KLAIM SAYA'), findsNothing);
    expect(find.text('KLAIM MASUK'), findsNothing);
  });

  testWidgets('belum login menampilkan pesan masuk dulu', (tester) async {
    final server = FakeKlaimServer()..failStatus = 403;
    await pumpApp(tester, KlaimScreen(service: server.service));

    expect(find.text('Masuk dulu untuk melihat klaim.'), findsOneWidget);
  });

  testWidgets('galat server bisa dicoba lagi sampai berhasil', (tester) async {
    final server = FakeKlaimServer(role: 'penerima')..failStatus = 500;
    await pumpApp(tester, KlaimScreen(service: server.service));

    expect(find.text('Klaim belum dapat dimuat.'), findsOneWidget);

    server.failStatus = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('KLAIM SAYA'), findsOneWidget);
  });

  testWidgets('menanyakan peran ke server hanya sekali per tab dibuka', (
    tester,
  ) async {
    final server = FakeKlaimServer(role: 'penerima');
    await pumpApp(tester, KlaimScreen(service: server.service));

    expect(server.requestsTo('GET', r'/klaim/api/claim/role/$'), hasLength(1));
  });
}
