import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mbg_mobile/auth/auth_session.dart';
import 'package:mbg_mobile/main.dart';
import 'package:mbg_mobile/screens/laporan/laporan.dart';
import 'package:mbg_mobile/screens/laporan/laporan_screen.dart';

Map<String, dynamic> report({int id = 7, int? portions = 1250}) => {
  'id': id,
  'judul': 'Dampak Desember $id',
  'periode_mulai': '2026-12-01',
  'periode_selesai': '2026-12-09',
  'status_label': portions == null ? 'Draf' : 'Siap',
  'catatan': '',
  'total_porsi': portions,
  'jumlah_donor': portions == null ? null : 1,
  'jumlah_penerima': portions == null ? null : 2,
  'jumlah_klaim': portions == null ? null : 3,
  'dibuat_oleh': 'admin',
};

http.Response jsonResponse(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, dynamic> page(
  List<Object> results, {
  String? next,
  String? previous,
}) => {'count': 2, 'next': next, 'previous': previous, 'results': results};

AuthSession sessionFor(Future<http.Response> Function(http.Request) handler) =>
    AuthSession(
      baseUrl: Uri.parse('https://test.example'),
      client: MockClient(handler),
    )..user = {'role': 'admin'};

void main() {
  testWidgets(
    'admin navigation opens reports using injected session and current fields',
    (tester) async {
      final paths = <String>[];
      final session = sessionFor((request) async {
        paths.add(request.url.path);
        return jsonResponse(page([report()]));
      });
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: MainNavigation(session: session),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Laporan'));
      await tester.pumpAndSettle();
      expect(paths, contains('/laporan/api/laporan/'));
      expect(find.text('Dampak Desember 7'), findsOneWidget);
      expect(find.text('1 Des 2026 – 9 Des 2026'), findsOneWidget);
      expect(find.text('1.250 porsi tersalurkan'), findsOneWidget);
    },
  );

  testWidgets('detail fetches donor rows and back returns to list', (
    tester,
  ) async {
    final session = sessionFor((request) async {
      if (request.url.path.endsWith('/7/')) {
        return jsonResponse({
          ...report(),
          'rincian_donor': [
            {
              'donor_id': null,
              'nama': 'Donor dihapus',
              'jenis': 'Tidak tersedia',
              'total_porsi': 1250,
              'jumlah_penerima': 2,
            },
          ],
        });
      }
      return jsonResponse(page([report()]));
    });
    await tester.pumpWidget(MaterialApp(home: LaporanScreen(session: session)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dampak Desember 7'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Laporan'), findsOneWidget);
    expect(find.text('Porsi tersalurkan'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Donor dihapus'), 200);
    expect(find.text('1.250 porsi · 2 penerima'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Laporan Dampak'), findsOneWidget);
  });

  testWidgets('pagination fetches subsequent pages on the session origin', (
    tester,
  ) async {
    final requests = <Uri>[];
    final session = sessionFor((request) async {
      requests.add(request.url);
      if (request.url.queryParameters['page'] == '2') {
        return jsonResponse(page([report(id: 8)], previous: '?page=1'));
      }
      return jsonResponse(
        page([report()], next: 'https://other.example/?page=2'),
      );
    });
    await tester.pumpWidget(MaterialApp(home: LaporanScreen(session: session)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Berikutnya'));
    await tester.pumpAndSettle();
    expect(find.text('Dampak Desember 8'), findsOneWidget);
    expect(
      requests.last.toString(),
      'https://test.example/laporan/api/laporan/?page=2',
    );
    await tester.tap(find.text('Sebelumnya'));
    await tester.pumpAndSettle();
    expect(find.text('Dampak Desember 7'), findsOneWidget);
  });

  testWidgets('access denied is clear and retry can recover to empty state', (
    tester,
  ) async {
    var fail = true;
    final session = sessionFor(
      (_) async => fail
          ? jsonResponse({'detail': 'Forbidden'}, 403)
          : jsonResponse(page([])),
    );
    await tester.pumpWidget(MaterialApp(home: LaporanScreen(session: session)));
    await tester.pumpAndSettle();
    expect(
      find.text('Masuk dengan akun admin untuk melihat laporan.'),
      findsOneWidget,
    );
    fail = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada laporan.'), findsOneWidget);
  });

  testWidgets('draft metrics and legacy donor detail stay unavailable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final session = sessionFor(
      (request) async => jsonResponse(
        request.url.path.endsWith('/7/')
            ? report(portions: null)
            : page([report(portions: null)]),
      ),
    );
    await tester.pumpWidget(MaterialApp(home: LaporanScreen(session: session)));
    await tester.pumpAndSettle();
    expect(find.text('Porsi tersalurkan belum dihitung'), findsOneWidget);
    await tester.tap(find.text('Dampak Desember 7'));
    await tester.pumpAndSettle();
    expect(find.text('Belum dihitung'), findsNWidgets(4));
    await tester.scrollUntilVisible(
      find.text('Rincian donor belum tersedia untuk laporan ini.'),
      200,
    );
    expect(tester.takeException(), isNull);
    expect(angkaLaporan(0), '0');
  });

  testWidgets('deleted detail returns recoverable not-found state', (
    tester,
  ) async {
    final session = sessionFor(
      (request) async => request.url.path.endsWith('/7/')
          ? jsonResponse({'detail': 'Not found'}, 404)
          : jsonResponse(page([report()])),
    );
    await tester.pumpWidget(MaterialApp(home: LaporanScreen(session: session)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dampak Desember 7'));
    await tester.pumpAndSettle();
    expect(
      find.text('Laporan atau halaman ini sudah tidak tersedia.'),
      findsOneWidget,
    );
  });

  test(
    'requests carry login cookie and decode UTF-8 through AuthSession',
    () async {
      final requests = <http.Request>[];
      final session = sessionFor((request) async {
        requests.add(request);
        if (request.url.path == '/api/auth/csrf/') {
          return jsonResponse({'csrfToken': 'token'});
        }
        if (request.url.path == '/api/auth/login/') {
          return http.Response(
            '{}',
            200,
            headers: {'set-cookie': 'sessionid=test; Path=/'},
          );
        }
        if (request.url.path == '/api/auth/me/') {
          return jsonResponse({'role': 'admin'});
        }
        return jsonResponse(
          page([
            {...report(), 'judul': 'Donasi Café'},
          ]),
        );
      });
      await session.login('admin', 'password');
      final data = await LaporanService(session).daftar(1);
      expect(data.laporan.single.judul, 'Donasi Café');
      expect(requests.last.headers['cookie'], contains('sessionid=test'));
    },
  );
}
