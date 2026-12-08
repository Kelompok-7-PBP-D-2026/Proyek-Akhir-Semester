import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mbg_mobile/auth/auth_session.dart';
import 'package:mbg_mobile/screens/profil/profil_edit_screen.dart';
import 'package:mbg_mobile/screens/profil/profil_screen.dart';

void main() {
  testWidgets('edit shows field errors and clears them', (tester) async {
    final session =
        AuthSession(
            client: MockClient((request) async {
              if (request.url.path.endsWith('/csrf/')) {
                return http.Response('{"csrfToken":"token"}', 200);
              }
              return http.Response(
                '{"errors":{"kontak":[{"message":"This field is required.","code":"required"}]}}',
                400,
              );
            }),
          )
          ..user = {
            'role': 'donor',
            'profile': {'jenis': 'kantin'},
          };
    await tester.pumpWidget(
      MaterialApp(home: ProfilEditScreen(session: session)),
    );
    await tester.scrollUntilVisible(
      find.text('Simpan perubahan'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('edit_kontak')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('edit_kontak')))
          .decoration!
          .errorText,
      'Kolom ini wajib diisi.',
    );
    await tester.enterText(find.byKey(const Key('edit_kontak')), '123');
    await tester.pump();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('edit_kontak')))
          .decoration!
          .errorText,
      isNull,
    );
  });
  testWidgets('login explains invalid credentials', (tester) async {
    final session = AuthSession(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/csrf/')) {
          return http.Response('{"csrfToken":"token"}', 200);
        }
        return http.Response('{"error":"Invalid credentials"}', 401);
      }),
    );
    await tester.pumpWidget(MaterialApp(home: ProfilScreen(session: session)));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Masuk'));
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Username atau password salah.'), findsOneWidget);
  });
}
