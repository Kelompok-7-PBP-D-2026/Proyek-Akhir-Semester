import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mbg_mobile/auth/auth_session.dart';
import 'package:mbg_mobile/screens/donasi/donation_detail_screen.dart';
import 'package:mbg_mobile/screens/donasi/donation_service.dart';

void main() {
  final item = {
    'id': 7,
    'nama': 'Nasi ayam bakar box',
    'jumlah_porsi': 26,
    'lokasi': 'Fasilkom UI',
    'waktu_tersedia': '2027-01-01T02:00:00Z',
    'waktu_akhir_pengambilan': '2027-01-01T04:00:00Z',
    'status': 'tersedia',
    'status_tampilan': 'Tersedia',
    'can_edit': true,
    'jumlah_klaim_aktif': 1,
  };

  testWidgets(
    'confirmation refreshes claim count and cancel preserves donation',
    (tester) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var reads = 0;
      var deletes = 0;
      final client = MockClient((request) async {
        if (request.method == 'DELETE') {
          deletes++;
          return http.Response('', 204);
        }
        reads++;
        return http.Response(
          jsonEncode({...item, 'jumlah_klaim_aktif': reads == 1 ? 1 : 3}),
          200,
        );
      });
      final session = AuthSession(client: client)..user = {'role': 'donor'};
      addTearDown(session.dispose);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: DonationDetailScreen(
            id: 7,
            service: DonationService(client: client),
            session: session,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(reads, 2);
      expect(
        find.text('Ada 3 klaim aktif yang ikut dibatalkan.'),
        findsOneWidget,
      );
      expect(
        find.text(
          '"Nasi ayam bakar box" akan hilang dari daftar dan tidak bisa dikembalikan.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Batal'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(deletes, 0);
      expect(find.text('Hapus donasi ini?'), findsNothing);
    },
  );

  testWidgets(
    'unknown claim count prevents an inaccurate delete confirmation',
    (tester) async {
      final withoutCount = {...item}..remove('jumlah_klaim_aktif');
      var deletes = 0;
      final client = MockClient((request) async {
        if (request.method == 'DELETE') deletes++;
        return http.Response(jsonEncode(withoutCount), 200);
      });
      final session = AuthSession(client: client)..user = {'role': 'donor'};
      addTearDown(session.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: DonationDetailScreen(
            id: 7,
            service: DonationService(client: client),
            session: session,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(
        find.text('Informasi klaim belum dapat dimuat. Coba lagi.'),
        findsOneWidget,
      );
      expect(find.text('Ya, hapus'), findsNothing);
      expect(deletes, 0);
    },
  );
}
