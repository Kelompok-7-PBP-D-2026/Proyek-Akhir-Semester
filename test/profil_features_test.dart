import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;
import 'package:mbg_mobile/auth/auth_session.dart';
import 'package:mbg_mobile/screens/profil/profil_screen.dart';

void main() {
  testWidgets('pendaftaran donor mengirim data dan masuk', (tester) async {
    Map<String, dynamic>? posted;
    final session = AuthSession(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/register/')) {
          posted = jsonDecode(request.body);
          return http.Response('{}', 201);
        }
        if (request.url.path.endsWith('/me/')) {
          return http.Response(
            jsonEncode({'username': 'baru', 'role': 'donor', 'profile': null}),
            200,
          );
        }
        return http.Response(jsonEncode({'csrfToken': 'token'}), 200);
      }),
      baseUrl: Uri.parse('https://example.com'),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(splashFactory: NoSplash.splashFactory),
        home: ProfilScreen(session: session),
      ),
    );
    await tester.ensureVisible(find.text('Daftar Akun'));
    await tester.tap(find.text('Daftar Akun'));
    await tester.pumpAndSettle();
    for (final entry in {
      'username': 'baru',
      'password1': 'passwordku123!',
      'password2': 'passwordku123!',
      'nama_unit': 'Unit',
      'kontak': 'kontak',
    }.entries) {
      await tester.enterText(
        find.byKey(Key('register_${entry.key}')),
        entry.value,
      );
    }
    await tester.ensureVisible(find.text('Buat Akun'));
    await tester.tap(find.text('Buat Akun'));
    await tester.pumpAndSettle();
    expect(posted!['role'], 'donor');
    expect(posted!['nama_unit'], 'Unit');
    expect(session.user!['username'], 'baru');
  });
  testWidgets('daftar donor dapat difilter berdasarkan jenis', (tester) async {
    final session = AuthSession(
      client: MockClient(
        (request) async => http.Response(
          jsonEncode([
            {'nama_unit': 'Kantin A', 'jenis': 'kantin'},
            {'nama_unit': 'Katering B', 'jenis': 'katering'},
          ]),
          200,
        ),
      ),
      baseUrl: Uri.parse('https://example.com'),
    );
    session.user = {'username': 'andi', 'role': 'penerima', 'profile': null};
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(splashFactory: NoSplash.splashFactory),
        home: ProfilScreen(session: session),
      ),
    );
    await tester.tap(find.text('Daftar Donor'));
    await tester.pumpAndSettle();
    expect(find.text('Kantin A'), findsOneWidget);
    await tester.tap(find.text('Kantin Kampus (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Kantin A'), findsOneWidget);
    expect(find.text('Katering B'), findsNothing);
  });
  testWidgets('edit profil penerima mengirim field yang boleh diubah', (
    tester,
  ) async {
    Map<String, dynamic>? patch;
    final session = AuthSession(
      client: MockClient((request) async {
        if (request.method == 'PATCH') {
          patch = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'username': 'andi',
              'role': 'penerima',
              'profile': {
                'nama_lengkap': patch!['nama_lengkap'],
                'nim': '123',
                'fakultas': 'fasilkom',
                'kontak': 'abc',
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/auth/me/' && request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'username': 'andi',
              'role': 'penerima',
              'profile': {
                'nama_lengkap': patch!['nama_lengkap'],
                'nim': '123',
                'fakultas': 'fasilkom',
                'kontak': 'abc',
              },
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'csrfToken': 'token'}), 200);
      }),
      baseUrl: Uri.parse('https://example.com'),
    );
    session.user = {
      'username': 'andi',
      'role': 'penerima',
      'profile': {
        'nama_lengkap': 'Andi',
        'nim': '123',
        'fakultas': 'fasilkom',
        'kontak': 'abc',
      },
    };
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(splashFactory: NoSplash.splashFactory),
        home: ProfilScreen(session: session),
      ),
    );
    await tester.tap(find.text('Edit Profil'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('edit_nama_lengkap')), 'Budi');
    await tester.ensureVisible(find.text('Simpan perubahan'));
    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();
    expect(patch!['nama_lengkap'], 'Budi');
    expect(patch!.containsKey('nim'), false);
    expect(find.text('Budi'), findsWidgets);
  });
}
