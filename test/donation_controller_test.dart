import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mbg_mobile/screens/donasi/donation_controller.dart';
import 'package:mbg_mobile/screens/donasi/donation_cache.dart';
import 'package:mbg_mobile/screens/donasi/donation_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('offline cache survives a new controller and never substitutes filtered results', () async {
    SharedPreferences.setMockInitialValues({});
    const payload =
        '[{"id":1,"nama":"Roti","jumlah_porsi":2,"lokasi":"Fasilkom","waktu_tersedia":"2026-12-05T08:00:00+07:00","waktu_akhir_pengambilan":"2026-12-05T11:00:00+07:00","status":"tersedia","status_tampilan":"Tersedia"}]';
    final first = DonationController(
      DonationService(
        client: MockClient((_) async => http.Response(payload, 200)),
      ),
      cache: PreferencesDonationCache(),
    );
    await first.load();
    expect(first.isCached, false);
    first.dispose();
    final offline = DonationController(
      DonationService(
        client: MockClient((_) async => throw http.ClientException('offline')),
      ),
      cache: PreferencesDonationCache(),
    );
    await offline.load();
    expect(offline.isCached, true);
    expect(offline.page!.items.single.name, 'Roti');
    offline.query = 'nasi';
    await offline.load();
    expect(offline.state, DonationLoadState.error);
    expect(offline.isCached, false);
    offline.dispose();
  });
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
