import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mbg_mobile/screens/donasi/donation_controller.dart';
import 'package:mbg_mobile/screens/donasi/donation_service.dart';

void main() {
  test('loading, success, and error states follow server responses', () async {
    var fails = false;
    final pending = Completer<http.Response>();
    final client = MockClient(
      (_) => fails ? Future.value(http.Response('', 503)) : pending.future,
    );
    final controller = DonationController(DonationService(client: client));
    final request = controller.load();
    expect(controller.state, DonationLoadState.loading);
    pending.complete(http.Response(jsonEncode([]), 200));
    await request;
    expect(controller.state, DonationLoadState.success);
    expect(controller.page!.items, isEmpty);
    fails = true;
    await controller.load();
    expect(controller.state, DonationLoadState.error);
    controller.dispose();
  });

  test('search debounces and sends only the latest text', () async {
    final queries = <String?>[];
    final controller = DonationController(
      DonationService(
        client: MockClient((request) async {
          queries.add(request.url.queryParameters['q']);
          return http.Response('[]', 200);
        }),
      ),
    );
    controller.search('nas');
    controller.search('nasi');
    await Future<void>.delayed(const Duration(milliseconds: 450));
    expect(queries, ['nasi']);
    controller.dispose();
  });
}
