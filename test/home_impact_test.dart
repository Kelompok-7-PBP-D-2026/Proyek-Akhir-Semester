// Pengujian integrasi beranda bersama: API Laporan tetap milik Joshua.
// Mock hanya mengganti jaringan, sedangkan widget dan AuthSession tetap asli.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mbg_mobile/auth/auth_session.dart';
import 'package:mbg_mobile/screens/home/home_screen.dart';

http.Response response(Object data, [int status = 200]) => http.Response(
  jsonEncode(data),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, int> summary(int portions, int donors) => {
  'total_porsi': portions,
  'jumlah_donor': donors,
  'jumlah_penerima': 2,
  'jumlah_klaim': 3,
};

Future<void> showHome(
  WidgetTester tester,
  AuthSession session, {
  double width = 390,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      ),
      home: session.user?['role'] == 'admin'
          ? AdminHomeScreen(session: session, onNavigate: (_) {})
          : HomeScreen(session: session, onNavigate: (_) {}),
    ),
  );
  await tester.pump();
}

Future<void> scrollToImpact(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.text('porsi tersalurkan tahun ini'),
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pump();
}

void main() {
  for (final width in [390.0, 768.0]) {
    testWidgets('admin shares one annual summary at width $width', (
      tester,
    ) async {
      final requests = <Uri>[];
      final session = AuthSession(
        baseUrl: Uri.parse('https://test.example'),
        client: MockClient((request) async {
          requests.add(request.url);
          if (request.url.path == '/laporan/api/laporan/ringkasan/') {
            return response(summary(1250, 9));
          }
          return response({'count': 7});
        }),
      )..user = {'role': 'admin', 'username': 'Admin'};
      await showHome(tester, session, width: width);
      await tester.pumpAndSettle();
      // Kartu atas dan dampak bawah berbagi satu hasil; tidak membaca snapshot
      // laporan atau menjumlahkan donor yang sama beberapa kali.
      expect(find.text('1.250'), findsOneWidget);
      expect(find.text('9'), findsOneWidget);
      final preview = requests
          .where((u) => u.path.contains('ringkasan'))
          .single;
      expect(preview.origin, session.baseUrl.origin);
      expect(preview.queryParameters, isEmpty);
      expect(requests.any((u) => u.path == '/laporan/api/laporan/'), isFalse);
      await scrollToImpact(tester);
      expect(find.text('1.250'), findsWidgets);
      expect(find.text('9'), findsWidgets);
      expect(find.text('Data dampak belum tersedia.'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('loading and failure stay unknown; retry can return real zero', (
    tester,
  ) async {
    final pending = Completer<http.Response>();
    var attempts = 0;
    final session = AuthSession(
      client: MockClient((request) async {
        if (request.url.path.contains('ringkasan')) {
          attempts++;
          return attempts == 1 ? pending.future : response(summary(0, 0));
        }
        return response([]);
      }),
    )..user = {'role': 'admin'};
    await showHome(tester, session);
    await scrollToImpact(tester);
    expect(find.text('Memuat data dampak…'), findsOneWidget);
    pending.complete(response({'detail': 'Tidak tersedia'}, 503));
    await tester.pumpAndSettle();
    expect(find.text('Data dampak belum dapat dimuat.'), findsOneWidget);
    await tester.ensureVisible(find.text('Coba lagi'));
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text('0'), findsWidgets);
    expect(find.text('Data dampak belum dapat dimuat.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('refresh replaces old numbers and reloads venue count', (
    tester,
  ) async {
    var previews = 0;
    var venues = 0;
    final session = AuthSession(
      client: MockClient((request) async {
        if (request.url.path.contains('ringkasan')) {
          previews++;
          return response(summary(previews * 10, previews));
        }
        venues++;
        return response({'count': venues});
      }),
    )..user = {'role': 'admin'};
    await showHome(tester, session);
    await tester.pumpAndSettle();
    expect(find.text('10'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(previews, 2);
    expect(venues, 2);
    expect(find.text('20'), findsOneWidget);
    expect(find.text('10'), findsNothing);
  });

  for (final role in ['donor', 'penerima']) {
    testWidgets('$role retains error before impact section is built', (
      tester,
    ) async {
      final session = AuthSession(
        client: MockClient((request) async {
          if (request.url.path == '/laporan/api/laporan/ringkasan/') {
            return response({'detail': 'Belum tersedia'}, 503);
          }
          return response([]);
        }),
      )..user = {'role': role};
      await showHome(tester, session);
      await tester.pumpAndSettle();
      // Kegagalan sudah terjadi, tetapi kartu berada jauh di bawah layar.
      expect(tester.takeException(), isNull);
      await scrollToImpact(tester);
      expect(find.text('Data dampak belum dapat dimuat.'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('$role reads aggregate without requesting private reports', (
      tester,
    ) async {
      final requests = <String>[];
      final session = AuthSession(
        client: MockClient((request) async {
          requests.add(request.url.path);
          if (request.url.path == '/laporan/api/laporan/ringkasan/') {
            return response(summary(1250, 9));
          }
          return response([]);
        }),
      )..user = {'role': role};
      await showHome(tester, session);
      await tester.pumpAndSettle();
      await scrollToImpact(tester);
      expect(requests.where((path) => path.startsWith('/laporan/')), [
        '/laporan/api/laporan/ringkasan/',
      ]);
      expect(find.text('1.250'), findsOneWidget);
      expect(find.text('9'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
