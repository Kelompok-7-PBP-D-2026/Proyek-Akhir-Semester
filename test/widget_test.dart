import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mbg_mobile/auth/auth_session.dart';
import 'package:mbg_mobile/main.dart';

void main() {
  for (final role in ['donor', 'penerima']) {
    testWidgets('navbar dan beranda menyesuaikan peran $role', (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final requests = <Uri>[];
      final session = AuthSession(
        client: MockClient((request) async {
          requests.add(request.url);
          return http.Response('[]', 200);
        }),
      )..user = {'username': 'Rindu', 'role': role};
      await tester.pumpWidget(
        MaterialApp(home: MainNavigation(session: session)),
      );
      await tester.pumpAndSettle();
      expect(
        requests.first.queryParameters['mine'],
        role == 'donor' ? '1' : null,
      );
      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text(role == 'donor' ? 'Donasi' : 'Makanan'), findsOneWidget);
      expect(
        find.text(role == 'donor' ? 'Klaim masuk' : 'Klaim'),
        findsOneWidget,
      );
      expect(find.text('Venue'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);
      expect(find.text('Halo, Rindu!'), findsOneWidget);
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      expect(find.text('Profil Pengguna'), findsOneWidget);
      await tester.tap(find.text('Beranda'));
      await tester.pumpAndSettle();
      expect(find.text('Halo, Rindu!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
