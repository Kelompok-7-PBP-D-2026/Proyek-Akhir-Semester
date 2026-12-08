import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mbg_mobile/auth/auth_session.dart';
import 'package:mbg_mobile/screens/profil/profil_screen.dart';

void main() {
  testWidgets('profil memakai data sesi dan logout mengembalikan formulir', (
    tester,
  ) async {
    var loggedOut = false;
    final session = AuthSession(
      baseUrl: Uri.parse('https://example.com'),
      client: MockClient((request) async {
        if (request.url.path.endsWith('/csrf/')) {
          return http.Response('{"csrfToken":"token"}', 200);
        }
        if (request.url.path.endsWith('/logout/')) loggedOut = true;
        return http.Response('{}', 200);
      }),
    );
    session.user = {
      'username': 'andi',
      'role': 'penerima',
      'profile': {'nama_lengkap': 'Andi', 'kontak': '123'},
    };
    await tester.pumpWidget(MaterialApp(home: ProfilScreen(session: session)));
    expect(find.text('Andi'), findsWidgets);
    expect(find.text('123'), findsOneWidget);
    expect(
      find.text(
        'Akunmu sudah diverifikasi admin. Kamu bisa memposting donasi.',
      ),
      findsNothing,
    );
    await tester.tap(find.byTooltip('Keluar'));
    await tester.pumpAndSettle();
    expect(loggedOut, isTrue);
    expect(session.user, isNull);
    expect(find.text('Masuk ke akunmu'), findsOneWidget);
  });
  testWidgets('login menampilkan desain dan toggle password', (tester) async {
    final session = AuthSession(
      baseUrl: Uri.parse('https://example.com'),
      client: MockClient((request) async => http.Response('{}', 401)),
    );
    await tester.pumpWidget(MaterialApp(home: ProfilScreen(session: session)));
    await tester.pumpAndSettle();
    expect(find.text('Masuk ke akunmu'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byKey(const Key('password'))).obscureText,
      isTrue,
    );
    await tester.tap(find.byTooltip('Tampilkan password'));
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byKey(const Key('password'))).obscureText,
      isFalse,
    );
  });
}
