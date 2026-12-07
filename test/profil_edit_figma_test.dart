import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mbg_mobile/auth/auth_session.dart';
import 'package:mbg_mobile/screens/profil/profil_edit_screen.dart';

void main() {
  testWidgets('edit profile presents Figma heading and supported fields', (
    tester,
  ) async {
    final session = AuthSession()
      ..user = {
        'role': 'donor',
        'profile': {'nama_unit': 'Kantin', 'jenis': 'kantin'},
      };
    await tester.pumpWidget(
      MaterialApp(home: ProfilEditScreen(session: session)),
    );
    expect(find.text('EDIT PROFIL'), findsOneWidget);
    expect(find.text('Nama unit'), findsOneWidget);
    expect(find.byKey(const Key('edit_nama_unit')), findsOneWidget);
    expect(find.text('Ganti foto'), findsNothing);
  });
  testWidgets(
    'saving sends edited recipient fields and refreshes the session',
    (tester) async {
      Map<String, dynamic>? sent;
      final user = {
        'role': 'penerima',
        'profile': {
          'nama_lengkap': 'Nama Lama',
          'fakultas': 'Fasilkom',
          'kontak': '123',
        },
      };
      final session = AuthSession(
        client: MockClient((request) async {
          if (request.url.path == '/api/auth/csrf/') {
            return http.Response(jsonEncode({'csrfToken': 'token'}), 200);
          }
          if (request.method == 'PATCH') {
            sent = jsonDecode(request.body) as Map<String, dynamic>;
          }
          return http.Response(jsonEncode(user), 200);
        }),
      )..user = user;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(splashFactory: NoSplash.splashFactory),
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ProfilEditScreen(session: session),
                ),
              ),
              child: const Text('Buka'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Buka'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('edit_nama_lengkap')),
        'Nama Baru',
      );
      await tester.ensureVisible(find.text('Simpan perubahan'));
      await tester.tap(find.text('Simpan perubahan'));
      await tester.pumpAndSettle();
      expect(sent, {
        'nama_lengkap': 'Nama Baru',
        'fakultas': 'Fasilkom',
        'kontak': '123',
      });
      expect(find.text('Buka'), findsOneWidget);
    },
  );
}
