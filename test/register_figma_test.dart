import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mbg_mobile/auth/auth_session.dart';
import 'package:mbg_mobile/screens/profil/register_screen.dart';

void main() {
  testWidgets('role cards switch the real registration fields', (tester) async {
    await tester.pumpWidget(MaterialApp(home: RegisterScreen(session: AuthSession())));
    expect(find.text('Aku Donor'), findsOneWidget);
    expect(find.byKey(const Key('register_nama_unit')), findsOneWidget);
    await tester.tap(find.text('Aku Penerima'));
    await tester.pump();
    expect(find.byKey(const Key('register_nama_lengkap')), findsOneWidget);
    expect(find.byKey(const Key('register_nama_unit')), findsNothing);
  });
}
