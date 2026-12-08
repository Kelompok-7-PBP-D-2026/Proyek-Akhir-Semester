import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mbg_mobile/auth/auth_session.dart';
import 'package:mbg_mobile/screens/profil/donor_list_screen.dart';

void main() {
  testWidgets('shows data-driven category counts and filters donor names', (
    tester,
  ) async {
    final session = AuthSession(
      client: MockClient((request) async {
        expect(request.url.path, '/api/profil-donor/');
        return http.Response(
          jsonEncode([
            {
              'nama_unit': 'Kantin Teknik',
              'jenis': 'kantin',
              'alamat': 'Teknik',
            },
            {
              'nama_unit': 'BEM Fasilkom',
              'jenis': 'panitia_acara',
              'alamat': 'Fasilkom',
            },
          ]),
          200,
        );
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(splashFactory: NoSplash.splashFactory),
        home: DonorListScreen(session: session),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Semua (2)'), findsOneWidget);
    expect(find.text('Kantin Kampus (1)'), findsOneWidget);
    expect(find.text('Himpunan / UKM (0)'), findsNothing);
    await tester.tap(find.text('Kantin Kampus (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Kantin Teknik'), findsOneWidget);
    expect(find.text('BEM Fasilkom'), findsNothing);
    await tester.tap(find.text('Semua (2)'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'bem');
    await tester.pumpAndSettle();
    expect(find.text('BEM Fasilkom'), findsOneWidget);
    expect(find.text('Kantin Teknik'), findsNothing);
  });
}
