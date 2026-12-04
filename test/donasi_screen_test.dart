import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mbg_mobile/screens/donasi/donasi_screen.dart';
import 'package:mbg_mobile/screens/donasi/donation_service.dart';

void main() {
  testWidgets('empty state clears search and time filters', (tester) async {
    final requests = <Uri>[];
    final service = DonationService(
      client: MockClient((request) async {
        requests.add(request.url);
        return http.Response('[]', 200);
      }),
    );
    await tester.pumpWidget(MaterialApp(home: DonasiScreen(service: service)));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada donasi di sini'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'nasi');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters['q'], 'nasi');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Lihat semua donasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lihat semua donasi'));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters, isEmpty);
    expect(find.text('nasi'), findsNothing);
  });
}
