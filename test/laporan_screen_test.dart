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
      expect(find.text('LAPORAN DAMPAK'), findsOneWidget);
      expect(find.text('Dampak Desember 7'), findsOneWidget);
      expect(find.text('1 Des 2026 – 9 Des 2026 · Siap'), findsOneWidget);
      expect(find.text('1.250'), findsWidgets);
      expect(find.text('Lihat'), findsOneWidget);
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
    expect(find.text('Detail laporan'), findsOneWidget);
    expect(find.text('DAMPAK DESEMBER 7'), findsOneWidget);
    expect(find.text('SDG 2'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Donor dihapus'),
      200,
      scrollable: find.descendant(
        of: find.byType(ListView).last,
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Tidak tersedia · 2 penerima'), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('LAPORAN DAMPAK'), findsOneWidget);
  });

  testWidgets('pagination fetches subsequent pages on the session origin', (
    tester,
  ) async {
    final requests = <Uri>[];
    final session = sessionFor((request) async {
      if (request.url.path == '/laporan/api/laporan/ringkasan/') {
        return jsonResponse({
          'total_porsi': 1250,
          'jumlah_donor': 1,
          'jumlah_penerima': 2,
          'jumlah_klaim': 3,
        });
      }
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
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Berikutnya'));
    await tester.pumpAndSettle();
    expect(find.text('Dampak Desember 8'), findsOneWidget);
    expect(
      requests.last.toString(),
      'https://test.example/laporan/api/laporan/?page=2',
    );
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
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
    expect(find.text('—'), findsNWidgets(3));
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

  testWidgets('search and status filter pass q and status query parameters', (
    tester,
  ) async {
    final requests = <Uri>[];
    final session = sessionFor((request) async {
      if (request.url.path == '/laporan/api/laporan/ringkasan/') {
        return jsonResponse({
          'total_porsi': 1250,
          'jumlah_donor': 1,
          'jumlah_penerima': 2,
          'jumlah_klaim': 3,
        });
      }
      requests.add(request.url);
      if (request.url.queryParameters['status'] == 'draf') {
        return jsonResponse(page([report(id: 9, portions: null)]));
      }
      return jsonResponse(page([report()]));
    });
    await tester.pumpWidget(MaterialApp(home: LaporanScreen(session: session)));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Desember');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters['q'], 'Desember');

    await tester.tap(find.text('Draf'));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters['q'], 'Desember');
    expect(requests.last.queryParameters['status'], 'draf');
    expect(find.text('Dampak Desember 9'), findsOneWidget);
  });

  testWidgets('create report supports preview and posts new report', (
    tester,
  ) async {
    final requests = <http.Request>[];
    var created = false;
    final session = sessionFor((request) async {
      requests.add(request);
      if (request.url.path == '/laporan/api/laporan/pratinjau/') {
        return jsonResponse({
          'total_porsi': 450,
          'jumlah_donor': 3,
          'jumlah_penerima': 18,
          'jumlah_klaim': 12,
        });
      }
      if (request.method == 'POST' && request.url.path == '/laporan/api/laporan/') {
        created = true;
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        return jsonResponse({
          ...report(id: 11, portions: 450),
          'judul': body['judul'],
          'catatan': body['catatan'],
        }, 201);
      }
      return jsonResponse(
        page(created ? [{...report(id: 11, portions: 450), 'judul': 'Laporan Baru'}] : [report()]),
      );
    });

    await tester.pumpWidget(MaterialApp(home: LaporanScreen(session: session)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buat laporan'));
    await tester.pumpAndSettle();
    expect(find.text('BUAT LAPORAN'), findsOneWidget);

    await tester.tap(find.text('Hitung ulang'));
    await tester.pumpAndSettle();
    expect(find.text('450'), findsOneWidget);
    expect(
      find.text(
        'Angka diambil dari 12 klaim berstatus sudah diambil pada periode ini.',
      ),
      findsOneWidget,
    );

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Laporan Baru');
    await tester.enterText(fields.at(1), 'Catatan uji');

    final submitButton = find.text('Simpan laporan');
    await tester.drag(find.byType(ListView).last, const Offset(0, -350));
    await tester.pumpAndSettle();
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    final postReq = requests.firstWhere((r) => r.method == 'POST');
    final sentBody = jsonDecode(postReq.body) as Map<String, dynamic>;
    expect(sentBody['judul'], 'Laporan Baru');
    expect(sentBody['catatan'], 'Catatan uji');
    expect(find.text('LAPORAN DAMPAK'), findsOneWidget);
    expect(find.text('Laporan Baru'), findsOneWidget);
  });

  testWidgets('edit report sends PATCH and updates detail view', (
    tester,
  ) async {
    final requests = <http.Request>[];
    var edited = false;
    final session = sessionFor((request) async {
      requests.add(request);
      if (request.method == 'PATCH' && request.url.path == '/laporan/api/laporan/7/') {
        edited = true;
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        return jsonResponse({
          ...report(),
          'judul': body['judul'],
          'catatan': body['catatan'],
        });
      }
      if (request.url.path == '/laporan/api/laporan/7/') {
        return jsonResponse(report());
      }
      return jsonResponse(
        page([
          edited ? {...report(), 'judul': 'Laporan Diubah'} : report(),
        ]),
      );
    });

    await tester.pumpWidget(MaterialApp(home: LaporanScreen(session: session)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dampak Desember 7'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('EDIT LAPORAN'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Laporan Diubah');
    await tester.enterText(fields.at(1), 'Catatan baru');

    final saveButton = find.text('Simpan perubahan');
    await tester.drag(find.byType(ListView).last, const Offset(0, -350));
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(requests.any((r) => r.method == 'PATCH'), isTrue);
    expect(find.text('LAPORAN DIUBAH'), findsOneWidget);
    expect(find.text('Catatan baru'), findsOneWidget);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Laporan Diubah'), findsOneWidget);
  });

  testWidgets(
    'recalculate updates metrics and surfaces 503 message on failure',
    (tester) async {
      var failRecalc = true;
      final session = sessionFor((request) async {
        if (request.method == 'POST' &&
            request.url.path == '/laporan/api/laporan/7/hitung-ulang/') {
          if (failRecalc) {
            return jsonResponse({
              'detail': 'Perhitungan belum berhasil. Hasil sebelumnya tetap tersimpan.',
            }, 503);
          }
          return jsonResponse(report(portions: 2500));
        }
        if (request.url.path == '/laporan/api/laporan/7/') {
          return jsonResponse(report());
        }
        return jsonResponse(page([report()]));
      });

      await tester.pumpWidget(MaterialApp(home: LaporanScreen(session: session)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dampak Desember 7'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.more_horiz));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hitung ulang data'));
      await tester.pumpAndSettle();
      expect(
        find.text('Perhitungan belum berhasil. Hasil sebelumnya tetap tersimpan.'),
        findsOneWidget,
      );

      failRecalc = false;
      await tester.tap(find.byIcon(Icons.more_horiz));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hitung ulang data'));
      await tester.pumpAndSettle();
      expect(find.text('2.500'), findsOneWidget);
    },
  );

  testWidgets('delete report confirms and returns to refreshed list', (
    tester,
  ) async {
    var deleted = false;
    final session = sessionFor((request) async {
      if (request.method == 'DELETE' && request.url.path == '/laporan/api/laporan/7/') {
        deleted = true;
        return http.Response('', 204);
      }
      if (request.url.path == '/laporan/api/laporan/7/') {
        return jsonResponse(report());
      }
      return jsonResponse(page(deleted ? [] : [report()]));
    });

    await tester.pumpWidget(MaterialApp(home: LaporanScreen(session: session)));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView).last, const Offset(0, -250));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(find.text('Hapus laporan ini?'), findsOneWidget);

    await tester.tap(find.text('Ya, hapus'));
    await tester.pumpAndSettle();

    expect(deleted, isTrue);
    expect(find.text('LAPORAN DAMPAK'), findsOneWidget);
    expect(find.text('Belum ada laporan.'), findsOneWidget);
  });

  test('pesanLaporan parses Django 400 validation errors and 503 detail', () {
    final err400 = AuthException(
      400,
      jsonEncode({
        'errors': {
          'periode_selesai': [
            {
              'message': 'Tanggal akhir tidak boleh sebelum tanggal mulai.',
              'code': '',
            },
          ],
        },
      }),
    );
    expect(
      pesanLaporan(err400),
      'Tanggal akhir tidak boleh sebelum tanggal mulai.',
    );

    final err503 = AuthException(
      503,
      jsonEncode({'detail': 'Data klaim belum dapat dihitung.'}),
    );
    expect(pesanLaporan(err503), 'Data klaim belum dapat dihitung.');
  });

  testWidgets(
    'summary tiles read ringkasan endpoint instead of summing overlapping reports',
    (tester) async {
      final session = sessionFor((request) async {
        if (request.url.path == '/laporan/api/laporan/ringkasan/') {
          return jsonResponse({
            'periode_mulai': '2026-01-01',
            'periode_selesai': '2026-12-31',
            'total_porsi': 1500,
            'jumlah_donor': 12,
            'jumlah_penerima': 45,
            'jumlah_klaim': 30,
          });
        }
        return jsonResponse(
          page([
            report(id: 7, portions: 1250),
            report(id: 8, portions: 1250),
          ]),
        );
      });

      await tester.pumpWidget(MaterialApp(home: LaporanScreen(session: session)));
      await tester.pumpAndSettle();

      // Overlapping reports on the page total 2.500, but summary must show 1.500 from ringkasan/.
      expect(find.text('1.500'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('45'), findsOneWidget);
      expect(find.text('2.500'), findsNothing);
    },
  );
}
