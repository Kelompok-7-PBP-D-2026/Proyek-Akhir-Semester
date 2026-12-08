import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mbg_mobile/auth/auth_session.dart';
import 'package:mbg_mobile/screens/profil/register_screen.dart';

void main() {
  testWidgets(
    'registration shows password mismatch at field and clears on edit',
    (tester) async {
      final session = AuthSession(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/csrf/')) {
            return http.Response('{"csrfToken":"token"}', 200);
          }
          return http.Response(
            jsonEncode({
              'errors': {
                'password2': [
                  {
                    'message': 'The two password fields didn’t match.',
                    'code': 'password_mismatch',
                  },
                ],
              },
            }),
            400,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      await tester.pumpWidget(
        MaterialApp(home: RegisterScreen(session: session)),
      );
      await tester.ensureVisible(find.text('Daftar sebagai donor'));
      await tester.tap(find.text('Daftar sebagai donor'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('register_password2')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('register_password2')))
            .decoration!
            .errorText,
        'Konfirmasi password tidak cocok.',
      );
      expect(find.textContaining('password_mismatch'), findsNothing);
      await tester.enterText(
        find.byKey(const Key('register_password2')),
        'baru',
      );
      await tester.pump();
      expect(find.text('Konfirmasi password tidak cocok.'), findsNothing);
    },
  );
}
