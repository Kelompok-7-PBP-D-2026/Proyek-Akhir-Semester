import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mbg_mobile/auth/auth_session.dart';
import 'package:mbg_mobile/screens/profil/profil_screen.dart';

void main() {
  testWidgets('sesi yang sudah ada dipulihkan saat profil dibuka', (
    tester,
  ) async {
    final paths = <String>[];
    final session = AuthSession(
      baseUrl: Uri.parse('https://example.com'),
      client: MockClient((request) async {
        paths.add(request.url.path);
        if (request.url.path.endsWith('/csrf/')) {
          return http.Response('{"csrfToken":"abc"}', 200);
        }
        return http.Response('{"username":"alice","role":"donor"}', 200);
      }),
    );
    await tester.pumpWidget(MaterialApp(home: ProfilScreen(session: session)));
    await tester.pumpAndSettle();
    expect(find.text('alice'), findsOneWidget);
    expect(paths, ['/api/auth/csrf/', '/api/auth/me/']);
    expect(session.headers()['X-CSRFToken'], 'abc');
  });

  testWidgets('login menampilkan profil pengguna', (tester) async {
    var loggedIn = false;
    final session = AuthSession(
      baseUrl: Uri.parse('https://example.com'),
      client: MockClient((request) async {
        if (request.url.path.endsWith('/csrf/')) {
          return http.Response('{"csrfToken":"abc"}', 200);
        }
        if (request.url.path.endsWith('/login/')) {
          loggedIn = true;
          return http.Response('{}', 200);
        }
        if (request.url.path.endsWith('/logout/')) {
          return http.Response('{}', 200);
        }
        if (!loggedIn) return http.Response('{}', 401);
        return http.Response(
          '{"username":"alice","role":"donor","profile":{}}',
          200,
        );
      }),
    );
    await tester.pumpWidget(MaterialApp(home: ProfilScreen(session: session)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('username')), 'alice');
    await tester.enterText(find.byKey(const Key('password')), 'secret');
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('alice'), findsOneWidget);
    expect(find.byTooltip('Keluar'), findsOneWidget);
    await tester.tap(find.byTooltip('Keluar'));
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(find.byKey(const Key('password')));
    expect(field.controller!.text, isEmpty);
  });
}
